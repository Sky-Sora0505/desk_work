# プロンプトに環境名を出す。本番は赤で表示する。
case "$(cat /etc/practice/env_name 2>/dev/null)" in
  prd)    PS1='\[\e[1;41;97m\][本番]\[\e[0m\] \u@\h:\w\$ ' ;;
  stg)    PS1='\[\e[1;44;97m\][検証]\[\e[0m\] \u@\h:\w\$ ' ;;
  workpc) PS1='[作業PC] \u@\h:\w\$ ' ;;
esac
