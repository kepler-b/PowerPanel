Name:           powerpanel
Version:        1.0.0
Release:        1
Summary:        Lightweight Linux power management web application

License:        MIT
URL:            https://github.com/kepler-b/PowerPanel

Requires:       systemd
Requires:       sudo

%description
PowerPanel is a lightweight web application for managing Linux
power operations through a secure web interface.

%prep

%build

%install
install -d -m 0750 %{buildroot}/opt/powerpanel
install -d -m 0755 %{buildroot}/usr/local/bin
install -d -m 0755 %{buildroot}/etc/systemd/system
install -d -m 0755 %{buildroot}/etc/sudoers.d

cp -a %{_sourcedir}/publish/. %{buildroot}/opt/powerpanel/

install -m 0755 %{_sourcedir}/powerpanel \
    %{buildroot}/usr/local/bin/powerpanel

install -m 0644 %{_sourcedir}/powerpanel.service \
    %{buildroot}/etc/systemd/system/powerpanel.service

install -m 0440 %{_sourcedir}/powerpanel.sudoers \
    %{buildroot}/etc/sudoers.d/powerpanel

install -m 0440 %{_sourcedir}/powerpanel.path \
    %{buildroot}/etc/sudoers.d/powerpanel-path

%pre
if ! getent group powerpanel >/dev/null; then
    groupadd --system powerpanel
fi

if ! getent passwd powerpanel >/dev/null; then
    useradd --system \
        --gid powerpanel \
        --home-dir /opt/powerpanel \
        --shell /sbin/nologin \
        --no-create-home \
        powerpanel
fi

%post
chown powerpanel:powerpanel /opt/powerpanel
chmod 0750 /opt/powerpanel
chmod 0755 /opt/powerpanel/PowerPanel

systemctl daemon-reload
systemctl enable powerpanel.service
systemctl restart powerpanel.service

echo
echo "After installation, generate your login credentials:"
echo "  sudo powerpanel credentials reset"
echo

%preun
if [ "$1" -eq 0 ]; then
    systemctl stop powerpanel.service || :
    systemctl disable powerpanel.service || :
fi

%postun
systemctl daemon-reload

if [ "$1" -eq 0 ]; then
    rm -rf /opt/powerpanel
    rm -f /usr/local/bin/powerpanel
    rm -f /etc/sudoers.d/powerpanel
    rm -f /etc/sudoers.d/powerpanel-path

    if getent passwd powerpanel >/dev/null; then
        userdel powerpanel || :
    fi

    if getent group powerpanel >/dev/null; then
        groupdel powerpanel || :
    fi
fi

%files
%dir %attr(0750,powerpanel,powerpanel) /opt/powerpanel
/opt/powerpanel/*
%attr(0755,root,root) /usr/local/bin/powerpanel
%attr(0644,root,root) /etc/systemd/system/powerpanel.service
%attr(0440,root,root) /etc/sudoers.d/powerpanel
%attr(0440,root,root) /etc/sudoers.d/powerpanel-path

%changelog
* Mon Dec 21 2026 PowerPanel Maintainer - 1.0.0-1
- Initial RPM package