#!/usr/bin/env bash
command -v mpc > /dev/null || exit 1

ROOT="/media/musik"
DELETE_ME="${HOME}/.mpc_delete_me"
KEEP_ME="${DELETE_ME}.keep"
touch "$DELETE_ME"

if [[ $# == 0 ]]; then
        mpc -f "%file%" current >> "$DELETE_ME"

elif [[ "$1" == "undo" ]]; then
        CURRENT="$(mpc -f "%file%" current)" 
        grep -vF "$CURRENT" "$DELETE_ME" > "$DELETE_ME".tmp
        #wc -l "$DELETE_ME" "$DELETE_ME".tmp
        mv "$DELETE_ME".tmp "$DELETE_ME"

elif [[ "$1" == "cleanup" ]]; then
        CURRENT=$(mpc -f "%file%" current)
        grep -Fv "$CURRENT" "$DELETE_ME" | sort -u | \
                while read -r file; do
                        echo "$file"
                        # special case with double # at start
                        # then keep the file until next cleanup
                        # can of coruse be used with more # for even more delay
                        if [ "${file: 0:2}" == "##" ]; then
                                file="${file:1}"
                                echo "${file}" >> "$KEEP_ME"
                        elif [ "${file: -5}" == ".flac" ] || [ "${file: 0:1}" == "#" ]; then

                                if [ "${file: 0:1}" == "#" ]; then
                                        # if line starts with '#', then only remove from playlist
                                        file="${file:1}"
                                fi
                                mpc -f "%position% %file%" playlist |\
                                        grep -F "$file" |\
                                        tac |\
                                        while read -r pos _; do
                                                mpc del "$pos"
                                        done
                        elif [ "${file: -4}" == ".ogg" ]; then
                                rm "${ROOT}/${file}"
                        fi

                done | nl
        # end of while loop
        cp "$DELETE_ME" "$DELETE_ME".backup
        grep -F "$CURRENT" "$DELETE_ME".backup > "$DELETE_ME" 2> /dev/null || true
        if [ -e "$KEEP_ME" ]; then
                cat "$KEEP_ME" >> "$DELETE_ME"
                rm "$KEEP_ME"
        fi
fi

