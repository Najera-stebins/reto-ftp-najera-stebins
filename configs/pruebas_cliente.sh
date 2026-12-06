#!/bin/bash
p(){ echo -e "\e[1;32mstebins@cliente-ftp\e[0m:\e[1;34m~\e[0m\$ $1"; eval "$1"; }
case $1 in
1) rm -f catalogo.txt
p "lftp -u anonymous,a srv-win.empresa.test -e 'debug 5; get catalogo.txt; put intento.txt; rm leeme_publico.txt; cd ..; quote PWD; bye' |& grep -E '(--- (2[23][04]|226|250|257|550)|---. (AUTH|USER|RETR|STOR|DELE|CWD|PWD)|failed)'"
p "cat catalogo.txt";;
2) p "lftp -u fotografo,'Seri2026!' srv-win.empresa.test -e 'debug 5; quote PWD; cd ..; quote PWD; cd /Public; put reportaje_boda.txt; ls; bye' |& grep -E '(--- (2[23][04]|226|250|257|550)|---. (AUTH|USER|STOR|CWD|PWD|LIST)|failed|txt\$)'";;
3) p "printf 'user fotografo Seri2026!\nquit\n' | ftp -nv srv-win.empresa.test";;
4) p "curl -v -k --ssl-reqd --user 'fotografo:Seri2026!' ftp://srv-win.empresa.test/ |& grep -E 'Connected to|AUTH TLS|234|TLS|SSL connection|subject|USER|230|PROT|reportaje'";;
esac
