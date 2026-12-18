extends RefCounted
## GERADO por tools/fases/plantas.py: mude lá, não aqui.
## Andares do Capítulo 1 (Prédio do Discord), escritos em texto.
##
## Paredes e coisas:  #  parede     v  vidro (quebra com tiro)   T  mesa     R  rack de servidor
##                    K  carro      DD porta (sempre 2 ladrilhos)  X  saída    @  começo do jogador
## Pisos:             .  quadriculado   ,  carpete   ~  azulejo   :  grade de metal
##                    ;  asfalto        =  calçada/laje   _  madeira   "  carpete roxo   +  heliponto
##                    -  faixa da rua
## Inimigos (minúscula parado, maiúscula patrulha):
##                    p/P pistola   s/S doze   u/U MP5K   m/M taco ou cano   B Polvo
## Armas no chão:     1 MP5K  2 pistola  3 doze  4 taco  5 cano  6 katana  7 marreta
## "gente": [tipo, variante, centro em ladrilhos, graus] de quem não é capanga (ver gente.gd).
## "salas": nome e meio de cada sala, para o mapa do Tab.
## Andar com "tema" (ver cenario.gd) tem arte própria e uma lista "objetos"; os móveis sólidos dela
## bloqueiam os ladrilhos que cobrem.

