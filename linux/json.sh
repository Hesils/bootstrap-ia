#!/usr/bin/env bash
# A small JSON parser/serializer. Strings are kept as UTF-8 bytes.

json_quote() {
  local s=$1 c n i out='"'
  for ((i=0; i<${#s}; i++)); do
    c=${s:i:1}
    case $c in
      '"') out+='\"' ;;
      '\') out+='\\' ;;
      $'\b') out+='\b' ;;
      $'\f') out+='\f' ;;
      $'\n') out+='\n' ;;
      $'\r') out+='\r' ;;
      $'\t') out+='\t' ;;
      *) printf -v n '%d' "'$c"
         if ((n < 32)); then printf -v c '\\u%04x' "$n"; fi
         out+=$c ;;
    esac
  done
  REPLY=$out'"'
}

j_new() {
  ((J_COUNT+=1)); REPLY=$J_COUNT
  J_TYPE[REPLY]=$1 J_CHILD[REPLY]=0 J_LAST[REPLY]=0 J_NEXT[REPLY]=0 J_KEY[REPLY]='' J_VAL[REPLY]=''
}

j_add() {
  local parent=$1 child=$2
  if ((J_CHILD[parent] == 0)); then J_CHILD[parent]=$child
  else J_NEXT[${J_LAST[parent]}]=$child; fi
  J_LAST[parent]=$child
}

j_get() {
  local parent=$1 key=$2 i found=0
  for ((i=J_CHILD[parent]; i; i=J_NEXT[i])); do
    [[ ${J_KEY[i]} == "$key" ]] && found=$i
  done
  REPLY=$found
}

j_ws() {
  local c
  while ((J_POS < J_LEN)); do
    c=${J_TEXT:J_POS:1}
    case $c in ' '|$'\t'|$'\n'|$'\r') ((J_POS+=1));; *) break;; esac
  done
}

j_codepoint() {
  local n=$1 a b c d
  ((n > 0 && n <= 0x10ffff && (n < 0xd800 || n > 0xdfff))) || return 1
  if ((n < 128)); then printf -v REPLY "\\$(printf '%03o' "$n")"
  elif ((n < 2048)); then
    printf -v a '%03o' $((0xc0 | n >> 6)); printf -v b '%03o' $((0x80 | n & 63))
    printf -v REPLY "\\$a\\$b"
  elif ((n < 65536)); then
    printf -v a '%03o' $((0xe0 | n >> 12)); printf -v b '%03o' $((0x80 | n >> 6 & 63)); printf -v c '%03o' $((0x80 | n & 63))
    printf -v REPLY "\\$a\\$b\\$c"
  else
    printf -v a '%03o' $((0xf0 | n >> 18)); printf -v b '%03o' $((0x80 | n >> 12 & 63)); printf -v c '%03o' $((0x80 | n >> 6 & 63)); printf -v d '%03o' $((0x80 | n & 63))
    printf -v REPLY "\\$a\\$b\\$c\\$d"
  fi
}

j_string() {
  local c esc h h2 n n2 s='' code
  [[ ${J_TEXT:J_POS:1} == '"' ]] || return 1
  ((J_POS+=1))
  while ((J_POS < J_LEN)); do
    c=${J_TEXT:J_POS:1}; ((J_POS+=1))
    case $c in
      '"') REPLY=$s; return 0 ;;
      '\')
        ((J_POS < J_LEN)) || return 1
        esc=${J_TEXT:J_POS:1}; ((J_POS+=1))
        case $esc in
          '"'|'\'|'/') s+=$esc ;;
          b) s+=$'\b' ;; f) s+=$'\f' ;; n) s+=$'\n' ;; r) s+=$'\r' ;; t) s+=$'\t' ;;
          u)
            h=${J_TEXT:J_POS:4}; [[ $h =~ ^[0-9a-fA-F]{4}$ ]] || return 1
            ((J_POS+=4)); n=$((16#$h))
            if ((n >= 0xd800 && n <= 0xdbff)); then
              [[ ${J_TEXT:J_POS:2} == '\u' ]] || return 1
              ((J_POS+=2)); h2=${J_TEXT:J_POS:4}; [[ $h2 =~ ^[0-9a-fA-F]{4}$ ]] || return 1
              ((J_POS+=4)); n2=$((16#$h2))
              ((n2 >= 0xdc00 && n2 <= 0xdfff)) || return 1
              n=$((0x10000 + (n-0xd800)*1024 + n2-0xdc00))
            fi
            j_codepoint "$n" || return 1; s+=$REPLY ;;
          *) return 1 ;;
        esac ;;
      *) printf -v code '%d' "'$c"; ((code >= 32)) || return 1; s+=$c ;;
    esac
  done
  return 1
}

j_value() {
  local c id child key start rest token
  j_ws; ((J_POS < J_LEN)) || return 1
  c=${J_TEXT:J_POS:1}
  case $c in
    '{'|'[')
      if [[ $c == '{' ]]; then j_new object; else j_new array; fi
      id=$REPLY; ((J_POS+=1)); j_ws
      if [[ ${J_TEXT:J_POS:1} == '}' && $c == '{' || ${J_TEXT:J_POS:1} == ']' && $c == '[' ]]; then
        ((J_POS+=1)); REPLY=$id; return 0
      fi
      while :; do
        key=''
        if [[ $c == '{' ]]; then
          j_string || return 1; key=$REPLY; j_ws
          [[ ${J_TEXT:J_POS:1} == ':' ]] || return 1
          ((J_POS+=1))
        fi
        j_value || return 1; child=$REPLY; J_KEY[child]=$key; j_add "$id" "$child"; j_ws
        if [[ ${J_TEXT:J_POS:1} == '}' && $c == '{' || ${J_TEXT:J_POS:1} == ']' && $c == '[' ]]; then
          ((J_POS+=1)); REPLY=$id; return 0
        fi
        [[ ${J_TEXT:J_POS:1} == ',' ]] || return 1
        ((J_POS+=1)); j_ws
      done ;;
    '"') j_string || return 1; token=$REPLY; j_new string; J_VAL[REPLY]=$token ;;
    *)
      rest=${J_TEXT:J_POS}
      if [[ $rest =~ ^(true|false|null) ]]; then token=${BASH_REMATCH[1]}
      elif [[ $rest =~ ^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)? ]]; then token=${BASH_REMATCH[0]}
      else return 1; fi
      ((J_POS+=${#token})); j_new literal; J_VAL[REPLY]=$token ;;
  esac
}

json_read() {
  local file=$1 input bytecount
  [[ -f $file && -r $file ]] || return 1
  iconv -f UTF-8 -t UTF-8 "$file" >/dev/null 2>&1 || return 1
  bytecount=$(wc -c < "$file") || return 1
  input=$(cat -- "$file" && printf '\001') || return 1
  input=${input%$'\001'}
  ((${#input} == bytecount)) || return 1
  J_TEXT=$input J_POS=0 J_LEN=${#input} J_COUNT=0
  J_TYPE=() J_CHILD=() J_LAST=() J_NEXT=() J_KEY=() J_VAL=()
  j_value || return 1
  J_ROOT=$REPLY; j_ws
  ((J_POS == J_LEN))
}

j_set_string() {
  local parent=$1 key=$2 value=$3 id
  j_get "$parent" "$key"; id=$REPLY
  if ((id == 0)); then j_new string; id=$REPLY; J_KEY[id]=$key; j_add "$parent" "$id"; fi
  J_TYPE[id]=string J_VAL[id]=$value J_CHILD[id]=0 J_LAST[id]=0
  REPLY=$id
}

j_ensure_object() {
  local parent=$1 key=$2 id
  j_get "$parent" "$key"; id=$REPLY
  if ((id == 0)); then j_new object; id=$REPLY; J_KEY[id]=$key; j_add "$parent" "$id"; fi
  [[ ${J_TYPE[id]} == object ]] || return 1
  REPLY=$id
}

j_emit() {
  local id=$1 i comma='' quoted
  case ${J_TYPE[id]} in
    string) json_quote "${J_VAL[id]}"; printf '%s' "$REPLY" ;;
    literal) printf '%s' "${J_VAL[id]}" ;;
    object|array)
      if [[ ${J_TYPE[id]} == object ]]; then printf '{'; else printf '['; fi
      for ((i=J_CHILD[id]; i; i=J_NEXT[i])); do
        printf '%s' "$comma"; comma=,
        if [[ ${J_TYPE[id]} == object ]]; then json_quote "${J_KEY[i]}"; printf '%s:' "$REPLY"; fi
        j_emit "$i"
      done
      if [[ ${J_TYPE[id]} == object ]]; then printf '}'; else printf ']'; fi ;;
  esac
}
