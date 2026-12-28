#!/usr/bin/env bash

remove_christmas_songs()
{
        while read -r file; do
            echo '#'"$file" 
        done < "$JULLISTA" >> "$RMPL"
}

get_freq()
{
        local DOY
        DOY=$(date +%j)
        # Song frequency changes
        FREQ_L=12   # low
        FREQ_M=8    # midd
        FREQ_H=5    # high

        if (( DOY < FIRST_ADVENT + 14 )); then
                echo "$FREQ_M"
        elif (( DOY > DOY_XMAS )); then
                echo "$FREQ_L"
        else
                echo "$FREQ_H"
        fi
}

# Re-write of julmusik.sh without flock
# shellcheck disable=SC1091
source "${HOME}/src/utils.sh"

# Not before first of advent, all through 20 days after Christmas
DOY=$(date +%j)
DOW_XMAS="$(date --date="24 December" +%w)"
DOY_XMAS="$(date --date="24 December" +%j)"

FIRST_ADVENT=$((DOY_XMAS - DOW_XMAS - 7*3))
TWENTY_DAY=13  # January 13

if (( FIRST_ADVENT > DOY )); then
        print_warning "Det har inte varit första advent än."
        remove_christmas_songs
        exit 1
elif (( TWENTY_DAY >= DOY )); then
        print_warning "Tjugondagen har redan varit"
        remove_christmas_songs
        exit 1
fi


# List of directories relative mpd's music_directory.
JULLISTA="/media/musik/.spellistor/jullista.m3u"
RMPL="${HOME}/.mpc_delete_me"

if ! required_files "$JULLISTA" "$RMPL"; then
        exit 1
fi
if ! required_programs mpc spela_klart grep sort shuf read; then
        exit 1
fi

TEMP=$(mktemp)
sort -u "$JULLISTA" > "$TEMP"
mv -v "$TEMP" "$JULLISTA"

N=$(wc -l "$JULLISTA" | cut -d' ' -f1)
I=0
shuf "$JULLISTA" | while read -r file; do
        ((I++))
        FREQ=$(get_freq)
        printf "%d / %d. %s\n" "$I" "$N" "$file"
        if [[ -e "/media/musik/$file" ]]; then
                mpc insert "$file"
                # introduced a special case for rmpl
                echo "##${file}" >> "$RMPL"
                spela_klart "$FREQ"
        fi
done

echo "Slut!"
