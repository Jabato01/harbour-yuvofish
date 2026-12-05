Name:       harbour-yuvofish
Summary:    YuvoFish, an unofficial Yuvomi family planner client
Version:    0.1.0
Release:    4
License:    MIT
URL:        https://github.com/Jabato01/harbour-yuvofish
Source0:    %{name}-%{version}.tar.bz2
Requires:   sailfishsilica-qt5 >= 0.10.9
Requires:   sailfishsecretsdaemon
Requires:   sailfishsecretsdaemon-secretsplugins-default
BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  pkgconfig(Qt5Network)
BuildRequires:  pkgconfig(sailfishsecrets)
BuildRequires:  desktop-file-utils
BuildRequires:  qt5-qttools-linguist

%description
YuvoFish is an unofficial Sailfish OS client for Yuvomi, the self-hosted family planner:
shared calendars, tasks, shopping lists, meal plans, recipes, notes,
contacts, birthdays, budget, pantry, inventory, health and more, plus
household and user administration. Needs your own Yuvomi server.

%if 0%{?_chum}
Title: YuvoFish
Type: desktop-application
DeveloperName: Jabato01
Categories:
 - Office
 - Calendar
Custom:
  Repo: https://github.com/Jabato01/harbour-yuvofish
PackageIcon: https://raw.githubusercontent.com/Jabato01/harbour-yuvofish/main/icons/harbour-yuvofish.svg
AIRating: V
AINote: Written almost entirely by an AI coding assistant, tested on a device
Links:
  Bugtracker: https://github.com/Jabato01/harbour-yuvofish/issues
%endif

%prep
%setup -q -n %{name}-%{version}

%build
%qmake5 VERSION=%{version}
%make_build

%install
%qmake5_install

desktop-file-install --delete-original \
  --dir %{buildroot}%{_datadir}/applications \
  %{buildroot}%{_datadir}/applications/*.desktop

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png
