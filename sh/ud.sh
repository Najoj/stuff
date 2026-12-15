#!/usr/bin/env bash
source "${HOME}/src/utils.sh" || exit 1

function lock {
        NAME=$(basename "$0")
        LOCK="/tmp/${NAME}.lock"
        exec 8> "$LOCK"

        if ! flock -n -x 8; then
                echo "Uppdatering redan igång."
                exit 1
        fi
}

###

function extra {
        lock
        echo "Full uppgradering."
        date +"%F %T"

        sudo bash -c \
            "   export DEBIAN_FRONTEND=noninteractive
                apt-get $Q update                                           && \
                apt-get $Q autoclean                   --assume-yes         && \
                apt-get $Q clean                                            && \
                apt-get $Q autoremove                  --assume-yes         && \
                apt-get $Q dist-upgrade                --assume-yes           \
                        -o Dpkg::Options::=--force-confdef                    \
                        -o Dpkg::Options::=--force-confold                  && \
                \
                ${HOME}/src/update_hosts.sh
        " < /dev/null
        $SAVE && rm -v "${FILE}"
        avsluta
}

function regular {
        lock
        echo "Normal uppgradering."
        date +"%F %T"

        sudo bash -c \
            "   export DEBIAN_FRONTEND=noninteractive
                apt-get $Q update                                           && \
                apt-get $Q autoremove                  --assume-yes         && \
                apt-get $Q --only-upgrade upgrade      --assume-yes           \
                        -o Dpkg::Options::=--force-confdef                    \
                        -o Dpkg::Options::=--force-confold                  && \
                apt-get $Q autoclean                   --assume-yes
            " < /dev/null

        avsluta
}

function avsluta {
        $SAVE && date +%s | gzip - >> "$FILE"
        zsh "${HOME}/.oh-my-zsh/tools/upgrade.sh"
}

function check_update {
        # If file exists
        if [ -e "$FILE" ]; then
                # First line is last "extra update" date, and last is "regular update" date
                EXTRA=$(gunzip -c "$FILE" | head -n 1)
                REGULAR=$(gunzip -c "$FILE" | tail -n 1)

                # Calculates what $NOW should be
                EXTRAL=$((EXTRA+BIG_LIMIT))
                REGULARL=$((REGULAR+SMALL_LIMIT))

                # If limit is passed to one thing or the other thing
                if (( NOW > EXTRAL )); then
                        extra   2>&1 
                elif (( NOW >  REGULARL )); then
                        regular 2>&1 
                fi
        else
                extra 
        fi
}

function check {
        lock
        sudo apt-get update
        apt list --upgradable -a
}

function updatedates {
        # Updates the numbers
        ((NEXT_EXTRA=EXTRA+BIG_LIMIT))
        ((NEXT_REGULAR=REGULAR+SMALL_LIMIT))
        ((TOMORROW=NOW+60*60*24))


        if [ "$NEXT_REGULAR" -ge "$NEXT_EXTRA" ]; then
                NEXT_REGULAR=$NEXT_EXTRA
        fi

        echo -ne "dist-upgrade:   "
        if [ "$NEXT_EXTRA" -le "$NOW" ]; then
                echo "nu"
        else
                date --date=@"$NEXT_EXTRA" +"%a %_d %b %Y, klockan %T" \
                        | sed "s/$(date +"%a %_d %b %Y")/i dag/" \
                        | sed "s/$(date --date @"$TOMORROW" +"%a %_d %b %Y")/i morgon/" \
                        | sed "s/$(date +" %Y")//"

        fi

        echo -ne "     upgrade:   "
        if [ "$NEXT_REGULAR" -le "$NOW" ]; then
                echo "nu"
        else
                date --date=@"$NEXT_REGULAR" +"%a %_d %b %Y, klockan %T" \
                        | sed "s/$(date +"%a %_d %b %Y")/i dag/" \
                        | sed "s/$(date --date @"$TOMORROW" +"%a %_d %b %Y")/i morgon/" \
                        | sed "s/$(date +" %Y")//"
        fi
}

if ! required_programs fdupes apt-cache apt-get apt bc zcat gunzip date echo grep head less sed flock; then
        exit 1
fi

# Filer
FILE="${HOME}/.updatedate.gz"
EXTRA=$(gunzip -c "$FILE" | head -n 1)
REGULAR=$(gunzip -c "$FILE" | tail -n 1)
LOG="${HOME}/.update.log"
# Sekunder
BIG_LIMIT=$(( 365*60*60*24 / 12  )) # Once a month
SMALL_LIMIT=$(( BIG_LIMIT / 8 ))   # Eight times a month
NOW=$(date +%s)

# Lyckovariabel
SAVE=true

if (( $#  > 1 )); then
        echo "Only one argument is allowed." 1>&2
else
        case "${1}" in
                -c)
                        check
                        ;;
                -h)
                        echo "less $0"
                        ;;
                -s)
                        regular | tee -a "$LOG"
                        ;;
                -ts)
                        EXTRA=$(zcat "$FILE" | head -n 1)
                        REGULAR=$(zcat "$FILE" | tail -n 1)

                        EXTRAL=$((EXTRA+BIG_LIMIT-NOW))
                        REGULARL=$((REGULAR+SMALL_LIMIT-NOW))

                        if (( EXTRAL > REGULARL )); then
                                echo $REGULARL
                        else
                                echo $EXTRAL
                        fi

                        ;;
                -tx)
                        EXTRA=$(zcat "$FILE" | head -n 1)
                        EXTRAL=$((EXTRA+BIG_LIMIT-NOW))
                        echo $EXTRAL
                        ;;
                -w)
                        if [ -e "$FILE" ]; then
                                updatedates
                        else
                                echo "\"${FILE}\" does not exist." 1>&2
                        fi
                        ;;
                -x)
                        extra | tee "$LOG"
                        ;;
                *)
                        check_update | tee -a "$LOG"
                        ;;
        esac
fi

exit 0

