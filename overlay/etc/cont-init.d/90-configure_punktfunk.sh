
print_header "Configure punktfunk"

if ([ "${MODE}" != "s" ] && [ "${MODE}" != "secondary" ]); then
    if [ "${ENABLE_PUNKTFUNK:-}" = "true" ]; then
        if [ "${ENABLE_SUNSHINE:-}" = "true" ]; then
            print_warning "Both ENABLE_PUNKTFUNK and ENABLE_SUNSHINE are 'true'. They fight over port 47990 and the GameStream ports. Disabling Sunshine."
            sed -i 's|^autostart.*=.*$|autostart=false|' /etc/supervisor.d/sunshine.ini
        fi
        print_step_header "Enable punktfunk host and web console"
        sed -i 's|^autostart.*=.*$|autostart=true|' /etc/supervisor.d/punktfunk.ini

        mkdir -p "${USER_HOME:?}/.config/punktfunk"
        chown ${PUID}:${PGID} "${USER_HOME:?}/.config/punktfunk"
        chmod 700 "${USER_HOME:?}/.config/punktfunk"

        if [[ -e /dev/uinput ]]; then
            print_step_header "Allow punktfunk to create virtual gamepads (/dev/uinput)"
            chmod 0666 /dev/uinput
        else
            print_warning "/dev/uinput is missing: punktfunk cannot create virtual gamepads."
        fi
        if ! ls /dev/dri/renderD* &>/dev/null; then
            print_warning "No /dev/dri render node found: gamescope cannot start. Pass the GPU to the container."
        fi
    else
        print_step_header "Disable punktfunk"
        sed -i 's|^autostart.*=.*$|autostart=false|' /etc/supervisor.d/punktfunk.ini
    fi
else
    print_step_header "punktfunk not available when container is run in 'secondary' mode"
    sed -i 's|^autostart.*=.*$|autostart=false|' /etc/supervisor.d/punktfunk.ini
fi

echo -e "\e[34mDONE\e[0m"
