// Salas do coop do Degustador da Noite.
// O anfitrião abre wss://.../criar e recebe {tipo:"codigo"}; o convidado abre wss://.../entrar/CODIGO.
// Depois disso o Worker só repassa as mensagens de um para o outro (oferta, resposta e candidatos
// WebRTC). A partida em si vai direto entre os dois jogadores.

const LETRAS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"; // sem I, L, O, 0 e 1, que se confundem
const TAM_CODIGO = 5;
const VIDA_SALA_MS = 30 * 60 * 1000;
const STUN = [{ urls: ["stun:stun.cloudflare.com:3478", "stun:stun.l.google.com:19302"] }];

function novoCodigo() {
  const bytes = crypto.getRandomValues(new Uint8Array(TAM_CODIGO));
  return Array.from(bytes, (b) => LETRAS[b % LETRAS.length]).join("");
}

function limparCodigo(bruto) {
  return decodeURIComponent(bruto || "").toUpperCase().replace(/[^A-Z0-9]/g, "");
}

async function servidoresIce(env) {
  if (!env.TURN_ID || !env.TURN_TOKEN) return STUN;
  try {
    const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_ID}/credentials/generate-ice-servers`, {
      method: "POST",
      headers: { Authorization: `Bearer ${env.TURN_TOKEN}`, "Content-Type": "application/json" },
      body: JSON.stringify({ ttl: 86400 }),
    });
    if (!r.ok) return STUN;
    const dados = await r.json();
    return STUN.concat(dados.iceServers || []);
  } catch {
    return STUN;
  }
}

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    const partes = url.pathname.split("/").filter(Boolean);
    if (partes.length === 0) return new Response("degustador-salas ok\n");
    if (req.headers.get("Upgrade") !== "websocket") return new Response("use websocket\n", { status: 426 });
    if (partes[0] === "criar") {
      for (let tentativa = 0; tentativa < 6; tentativa++) {
        const codigo = novoCodigo();
        const sala = env.SALAS.get(env.SALAS.idFromName(codigo));
        const livre = await sala.fetch(`https://sala/livre`);
        if ((await livre.text()) !== "sim") continue;
        const u = new URL(req.url);
        u.pathname = `/sala/${codigo}/anfitriao`;
        return sala.fetch(new Request(u, req));
      }
      return new Response("sem codigo livre", { status: 503 });
    }
    if (partes[0] === "entrar" && partes[1]) {
      const codigo = limparCodigo(partes[1]);
      const sala = env.SALAS.get(env.SALAS.idFromName(codigo));
      const u = new URL(req.url);
      u.pathname = `/sala/${codigo}/convidado`;
      return sala.fetch(new Request(u, req));
    }
    return new Response("nao encontrado\n", { status: 404 });
  },
};

export class Sala {
  constructor(estado, env) {
    this.env = env;
    this.anfitriao = null;
    this.convidado = null;
    this.criada = 0;
  }

  async fetch(req) {
    const partes = new URL(req.url).pathname.split("/").filter(Boolean);
    if (partes[0] === "livre") {
      const viva = this.anfitriao && Date.now() - this.criada < VIDA_SALA_MS;
      return new Response(viva ? "nao" : "sim");
    }
    const [, codigo, papel] = partes;
    const par = new WebSocketPair();
    const [cliente, servidor] = Object.values(par);
    servidor.accept();
    const ice = await servidoresIce(this.env);
    if (papel === "anfitriao") {
      this.fechar(this.anfitriao);
      this.fechar(this.convidado);
      this.anfitriao = servidor;
      this.convidado = null;
      this.criada = Date.now();
      servidor.send(JSON.stringify({ tipo: "codigo", codigo, ice }));
    } else if (!this.anfitriao) {
      servidor.send(JSON.stringify({ tipo: "erro", erro: "codigo" }));
      servidor.close(4004, "codigo");
      return new Response(null, { status: 101, webSocket: cliente });
    } else if (this.convidado) {
      servidor.send(JSON.stringify({ tipo: "erro", erro: "cheia" }));
      servidor.close(4009, "cheia");
      return new Response(null, { status: 101, webSocket: cliente });
    } else {
      this.convidado = servidor;
      servidor.send(JSON.stringify({ tipo: "sala", codigo, ice }));
      this.mandar(this.anfitriao, { tipo: "entrou" });
    }
    servidor.addEventListener("message", (ev) => {
      const outro = servidor === this.anfitriao ? this.convidado : this.anfitriao;
      if (outro) outro.send(ev.data);
    });
    const saiu = () => {
      if (servidor === this.anfitriao) {
        this.anfitriao = null;
        this.mandar(this.convidado, { tipo: "erro", erro: "saiu" });
        this.fechar(this.convidado);
        this.convidado = null;
      } else if (servidor === this.convidado) {
        this.convidado = null;
        this.mandar(this.anfitriao, { tipo: "saiu" });
      }
    };
    servidor.addEventListener("close", saiu);
    servidor.addEventListener("error", saiu);
    return new Response(null, { status: 101, webSocket: cliente });
  }

  mandar(ws, msg) {
    try { ws && ws.send(JSON.stringify(msg)); } catch {}
  }

  fechar(ws) {
    try { ws && ws.close(1000, "fim"); } catch {}
  }
}
