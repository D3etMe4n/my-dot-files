function fish_greeting
    echo -ne '\x1b[92m'  # Set colour to primary (Noctalia bright2)
    echo '███████╗██╗  ██╗██╗   ██╗██████╗  █████╗ '
    echo '██╔════╝██║  ██║██║   ██║██╔══██╗██╔══██╗'
    echo '███████╗███████║██║   ██║██████╔╝███████║'
    echo '╚════██║██╔══██║██║   ██║██╔══██╗██╔══██║'
    echo '███████║██║  ██║╚██████╔╝██║  ██║██║  ██║'
    echo '╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝'
    set_color normal
    command -v fastfetch &> /dev/null && fastfetch --key-padding-left 5
end
