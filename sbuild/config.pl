# ~/.config/sbuild/config.pl

# ==================== Mirror / Proxy Configuration (change sources here) ====================

# Debian base mirror (regular debian builds; not used by revyos)
our $debian_mirror = 'http://mirrors.nju.edu.cn/debian/';
#   Alternatives:
#     http://mirrors.nju.edu.cn/debian/
#     http://mirrors.bfsu.edu.cn/debian/
#     http://mirrors.ustc.edu.cn/debian/
#     http://deb.debian.org/debian

# Debian security mirror (separate repository, not under the same path as the main one).
# Default policy:
#   - Official hosts (deb.debian.org / ftp.debian.org) do not necessarily mirror
#     debian-security -> use the official standalone repo
#     https://security.debian.org/debian-security (Fastly CDN anycast)
#   - Other mirrors (nju/ustc/bfsu etc.) usually mirror debian-security under the
#     same host -> derive it
# If your mirror does not mirror debian-security, just set the official or another one:
#   our $debian_security_mirror = 'https://security.debian.org/debian-security';
our $debian_security_mirror = $debian_mirror;
if ($debian_mirror =~ m{(?:deb|ftp)\.debian\.org/}) {
    $debian_security_mirror = 'https://security.debian.org/debian-security';
} else {
    $debian_security_mirror =~ s{/debian/?$}{/debian-security/};
}

# RevyOS mirror prefix (shared by v1.0/v2.0; change $revyos_mirror to switch)
our $revyos_mirror = 'https://repo.revyos.rv64gc.org:8443';
our $revyos_base2   = "$revyos_mirror/trixie/revyos-base";
our $revyos_addons2 = "$revyos_mirror/trixie/dev/revyos-addons";
our $revyos_base1   = "$revyos_mirror/revyos-base/";
our $revyos_addons1 = "$revyos_mirror/revyos-addons/";

# apt proxy (NOT baked into the tarball; revyos excluded). Default 127.0.0.1:3142 (apt-cacher-ng cache).
# Uses standard environment variables: http reads http_proxy/HTTP_PROXY, https reads
# https_proxy/HTTPS_PROXY; if https is unset it falls back to the http value.
our $apt_proxy       = $ENV{'http_proxy'}  // $ENV{'HTTP_PROXY'}  // 'http://127.0.0.1:3142';
our $apt_proxy_https = $ENV{'https_proxy'} // $ENV{'HTTPS_PROXY'} // $apt_proxy;

# Debian ports mirror (for architectures not yet in the official Debian release).
# debian-ports is only mirrored by a few mirrors (from ports.debian.org/mirrors):
# NJU, HIT, SJTUG, ftp.de.debian.org, ftp.kr.debian.org. Only these hosts are
# trusted; any other derived mirror falls back to the official
# http://deb.debian.org/debian-ports (HTTP so it is cached by apt-cacher).
my @debian_ports_mirror_hosts = qw(
    mirrors.nju.edu.cn
    mirrors.hit.edu.cn
    mirrors.sjtug.sjtu.edu.cn
    mirror.sjtu.edu.cn
    ftp.de.debian.org
    ftp.kr.debian.org
);
our $debian_ports_mirror = $debian_mirror;
$debian_ports_mirror =~ s{/debian/?$}{/debian-ports/};
{
    my ($host) = $debian_ports_mirror =~ m{^https?://([^/]+)};
    if (!grep { $host eq $_ } @debian_ports_mirror_hosts) {
        $debian_ports_mirror = 'http://deb.debian.org/debian-ports';
    }
}

# Architectures only available via debian-ports (not in the official Debian release).
my @debian_ports_archs = qw(alpha hppa hurd-amd64 hurd-i386 m68k powerpc ppc64 sh4 sparc64 x32);

# Debian release aliases - update when a new stable is released:
#   stable    = current stable release codename
#   oldstable = previous stable release codename
our $stable_codename    = 'trixie';
our $oldstable_codename = 'bookworm';

$chroot_mode = 'unshare';

$external_commands = {
"chroot-update-failed-commands" => [ [ '%SBUILD_SHELL' ] ],
"build-deps-failed-commands" => [ [ '%SBUILD_SHELL' ] ],
"build-failed-commands" => [ [ '%SBUILD_SHELL' ] ],
};

$unshare_mmdebstrap_keep_tarball = 1;
$unshare_mmdebstrap_max_age = 604800;

$unshare_mmdebstrap_distro_mangle = [
qr/^(experimental|rc-buggy|unreleased|sid|UNRELEASED.*)$/,
'unstable',
qr/^stable$/,
$stable_codename,
qr/^oldstable$/,
$oldstable_codename,
qr/^(.*?)-(backports|backports-sloppy|security|proposed-updates|updates)$/,
'$1',
# revyos-<dist> -> base suite (revyos-trixie -> trixie / revyos-sid -> sid)
qr/^revyos-(.*)$/,
'$1'
];
# http://mirrors.nju.edu.cn/debian/
# http://mirrors.bfsu.edu.cn/debian/
# http://cdn-fastly.deb.debian.org/debian
# http://deb.debian.org/debian
# Note: mmdebstrap 1.5.7 does not substitute %r in hooks; use the environment
# variable $MMDEBSTRAP_SUITE (the base suite after distro_mangle) instead.
# Keys must be qr// regexes; in sbuild 0.91.9 plain string keys are exact-match
# and '*' will not work.
$unshare_mmdebstrap_extra_args = [
    # All dists: install CA certs + apt-transport-https during bootstrap
    qr/.*/,
    [
        '--include=ca-certificates,apt-transport-https'
    ],

    # All dists: apt client behaviour baked into the tarball -
    # disable HTTP pipelining (nginx mirrors can reset connections during
    # high-bandwidth downloads, bug #973581) and force sha256 hashing
    qr/.*/,
    [
        '--aptopt=Acquire::http::Pipeline-Depth "0";',
        '--aptopt=Acquire::ForceHash "sha256";'
    ],

    # revyos: additionally install revyos-keyring
    qr/^revyos-/,
    [
        '--include=revyos-keyring'
    ],

    # All dists: rewrite sources.list to the debian mirror ($debian_mirror)

    qr/.*/,
    [
        '--setup-hook=rm -f "$1"/etc/apt/sources.list "$1"/etc/apt/sources.list.d/debian.sources "$1"/etc/apt/sources.list.d/*.list',
        '--setup-hook=echo "deb ' . $debian_mirror . ' $MMDEBSTRAP_SUITE main" > "$1"/etc/apt/sources.list',
        '--setup-hook=echo "deb-src ' . $debian_mirror . ' $MMDEBSTRAP_SUITE main" >> "$1"/etc/apt/sources.list',
    ],

    # --- RevyOS 2.0 (trixie), includes native amd64; placed last to override the debian sources above ---
    qr/^revyos-trixie/,
    [
        '--setup-hook=rm -f "$1"/etc/apt/sources.list "$1"/etc/apt/sources.list.d/debian.sources "$1"/etc/apt/sources.list.d/*.list',
        '--setup-hook=echo "deb [trusted=yes] ' . $revyos_addons2 . ' trixie main" > "$1"/etc/apt/sources.list',
        '--setup-hook=echo "deb [trusted=yes] ' . $revyos_base2 . ' trixie main contrib non-free non-free-firmware" >> "$1"/etc/apt/sources.list',
        '--setup-hook=echo "deb-src [trusted=yes] ' . $revyos_addons2 . ' trixie main" >> "$1"/etc/apt/sources.list',
        '--setup-hook=echo "deb-src [trusted=yes] ' . $revyos_base2 . ' trixie main contrib non-free non-free-firmware" >> "$1"/etc/apt/sources.list',
        # Strip [trusted=yes] right before the tarball is packed, so the final tarball
        # has no trusted and the build phase verifies via the installed revyos-keyring.
        '--customize-hook=sed -i "s/ \[trusted=yes\]//" "$1"/etc/apt/sources.list',
    ],

    # --- RevyOS 1.0 (sid, TH1520 only) ---
    qr/^revyos-sid/,
    [
        '--setup-hook=rm -f "$1"/etc/apt/sources.list "$1"/etc/apt/sources.list.d/debian.sources "$1"/etc/apt/sources.list.d/*.list',
        '--setup-hook=echo "deb [trusted=yes] ' . $revyos_base1 . ' sid main contrib non-free non-free-firmware" > "$1"/etc/apt/sources.list',
        '--setup-hook=echo "deb [trusted=yes] ' . $revyos_addons1 . ' revyos-addons main" >> "$1"/etc/apt/sources.list',
        # Only addons has source; revyos-base sid has NO source index (146B stub),
        # so do NOT add deb-src for base1 or apt update would fail.
        '--setup-hook=echo "deb-src [trusted=yes] ' . $revyos_addons1 . ' revyos-addons main" >> "$1"/etc/apt/sources.list',
        '--customize-hook=sed -i "s/ \[trusted=yes\]//" "$1"/etc/apt/sources.list',
    ],
];

# --- debian-ports override rules (appended last so they override the debian sources) ---
# Only fire for sid/unstable/experimental/unreleased (+UNRELEASED changelog dist) combined
# with a ports-only arch. Base is always the full ports "unstable" archive; the
# experimental/unreleased overlays are added at build time via $extra_repositories.
# debian-ports has no source archive, so source packages always come from the main
# debian mirror. Verification is revyos-style: [trusted=yes] is aligned on both
# the deb and deb-src lines during bootstrap, then stripped before packing, so
# the build phase verifies: ports via ports-keyring, main debian via
# debian-archive-keyring.
for my $arch (@debian_ports_archs) {
    push @$unshare_mmdebstrap_extra_args,
        qr/^(sid|unstable|experimental|unreleased|UNRELEASED.*)-$arch$/,
        [
            '--include=debian-ports-archive-keyring',
            '--include=debian-archive-keyring',
            '--setup-hook=rm -f "$1"/etc/apt/sources.list "$1"/etc/apt/sources.list.d/debian.sources "$1"/etc/apt/sources.list.d/*.list',
            # binary packages from debian-ports (it has no source archive);
            # source packages from the main debian mirror
            '--setup-hook=echo "deb [trusted=yes] ' . $debian_ports_mirror . ' unstable main" > "$1"/etc/apt/sources.list',
            '--setup-hook=echo "deb-src [trusted=yes] ' . $debian_mirror . ' unstable main" >> "$1"/etc/apt/sources.list',
            '--customize-hook=sed -i "s/ \[trusted=yes\]//" "$1"/etc/apt/sources.list',
        ];
}

# lintian
$lintian_opts = ['--display-info', '--display-experimental', '--verbose', '--pedantic', '--color', 'auto'];

use Dpkg::Arch qw(get_host_arch);

# config.pl is eval'd BEFORE sbuild parses the command line, so $distribution /
# $host_arch are still defaults and CLI overrides are not available yet. To build
# the --release/--arch passed to autopkgtest, we have to scan @ARGV ourselves to
# recover the actual distribution and architecture the user requested.
my $target_dist = 'unstable';        # fallback default
my $target_arch = get_host_arch();   # default = host arch

for (my $i = 0; $i < @ARGV; $i++) {
    my $arg  = $ARGV[$i];
    my $next = $ARGV[$i + 1];

    # Distribution: -d X | -dX | -d=X | --dist X | --dist=X    (sbuild option "d|dist=s")
    if ($arg eq '-d' || $arg eq '--dist') {
        $target_dist = $next if defined $next;
    } elsif ($arg =~ /^--dist=(.+)$/ || $arg =~ /^-d=?(.+)$/) {
        $target_dist = $1;

    # Architecture: --arch X | --arch=X | --host X | --host=X    (no -a short option; -A is --arch-all)
    } elsif ($arg eq '--arch' || $arg eq '--host') {
        $target_arch = $next if defined $next;
    } elsif ($arg =~ /^--(?:arch|host)=(.+)$/) {
        $target_arch = $1;
    }
}

# ===== apt proxy: not baked into the tarball, injected dynamically at build time =====
# mmdebstrap bootstrap: apt natively reads the lowercase http_proxy/https_proxy env
# (verified); mmdebstrap inherits the process env via system() (not filtered by
# sbuild's ENVIRONMENT_FILTER), so injecting here makes bootstrap use the proxy
# without writing it into the tarball.
# Build phase: sbuild's chroot commands drop proxy env vars via ENVIRONMENT_FILTER,
# so use chroot-setup-commands (runs as root) to write 99sbuild-proxy (sorts after
# 99mmdebstrap, overriding any baked-in residue in old tarballs).
if ($target_dist !~ /^revyos-/) {
    if ($apt_proxy eq 'DIRECT')       { delete $ENV{'http_proxy'}; }
    else                              { $ENV{'http_proxy'}  //= $apt_proxy; }
    if ($apt_proxy_https eq 'DIRECT') { delete $ENV{'https_proxy'}; }
    else                              { $ENV{'https_proxy'} //= $apt_proxy_https; }
    $external_commands->{'chroot-setup-commands'} = [
        [ 'sh', '-c', "echo 'Acquire::http::Proxy \"$apt_proxy\";' > /etc/apt/apt.conf.d/99sbuild-proxy && echo 'Acquire::https::Proxy \"$apt_proxy_https\";' >> /etc/apt/apt.conf.d/99sbuild-proxy" ]
    ];
}

# ===== suite split: variants reuse the base tarball + dynamically added sources =====
# Base tarballs are only built for the base suites (trixie/unstable/revyos-*).
# Variants (X-backports/X-security/X-proposed-updates/X-updates/experimental) reuse
# the base tarball via $chroot_aliases, and their sources are appended dynamically
# via $extra_repositories after the chroot is created but before build-dep
# resolution (written to sbuild-extra-repositories.list, not into bootstrap).
my $base_dist = $target_dist;
if ($target_dist =~ /^(.+?)-(backports|backports-sloppy|security|proposed-updates|updates)$/) {
    $base_dist = $1;
} elsif ($target_dist =~ /^(experimental|rc-buggy)$/) {
    $base_dist = 'unstable';
}
# $chroot_aliases: merge sbuild defaults + sid/stable/oldstable + dynamic variant aliases
my %dist_aliases = (
    'UNRELEASED' => 'unstable',       # sbuild default
    'rc-buggy'   => 'experimental',   # sbuild default
    'sid'        => 'unstable',
    'stable'     => $stable_codename,
    'oldstable'  => $oldstable_codename,
);
if ($base_dist ne $target_dist) {
    $dist_aliases{$target_dist} = $base_dist;
}
$chroot_aliases = \%dist_aliases;

# experimental: aspcud resolver, minimizing packages from experimental
if ($target_dist eq 'experimental') {
    $build_dep_resolver = 'aspcud';
    $aspcud_criteria = '-count(down),-count(changed,APT-Release:=/experimental/),-removed,-changed,-new';
}

# debian-ports arch detection + warning for unsupported dist combinations
my $is_ports_arch = grep { $_ eq $target_arch } @debian_ports_archs;
if ($is_ports_arch && $target_dist !~ /^(sid|unstable|experimental|unreleased|UNRELEASED.*)$/) {
    print STDERR "W: debian-ports only supports sid/unstable/experimental/unreleased; '$target_dist' will not use ports\n";
}

# Variant repos: dynamically appended at build time. The NotAutomatic priority of
# experimental/backports is handled by apt by default; variants are only used when
# the base does not satisfy a build-dep, which is the intended behaviour.
if ($target_dist =~ /^(experimental|rc-buggy)$/) {
    # binary from ports for ports archs; source always from the main debian mirror
    my $experimental_binary_mirror = $is_ports_arch ? $debian_ports_mirror : $debian_mirror;
    $extra_repositories = [
        "deb $experimental_binary_mirror experimental main",
        "deb-src $debian_mirror experimental main",
    ];
} elsif ($target_dist eq 'unreleased') {
    # unreleased is a debian-ports overlay (legacy/holdover suite, ~425 port-specific
    # packages); only applied for sid/unstable/experimental/unreleased, and only via explicit -d unreleased.
    # Its source is not available (ports has no source archive, main debian has no
    # such suite), so only the binary line is added.
    if ($is_ports_arch) {
        $extra_repositories = [
            "deb $debian_ports_mirror unreleased main",
        ];
    }
} elsif ($target_dist =~ /-security$/) {
    $extra_repositories = [
        "deb $debian_security_mirror $target_dist main",
        "deb-src $debian_security_mirror $target_dist main",
    ];
} elsif ($target_dist =~ /-(backports|backports-sloppy|proposed-updates|updates)$/) {
    $extra_repositories = [
        "deb $debian_mirror $target_dist main",
        "deb-src $debian_mirror $target_dist main",
    ];
}

# revyos and debian-ports builds: skip lintian / autopkgtest
# (debian-ports builds are cross-built via qemu; autopkgtest --release would fail
#  and lintian has little value on cross-built artifacts)
if ($target_dist =~ /^revyos-/ || $is_ports_arch) {
    $run_lintian      = 0;
    $run_autopkgtest  = 0;
    $autopkgtest_opts = undef;

    # Build products per (dist, arch) - revyos only:
    #   revyos-trixie amd64   : all + amd64 + source   (amd64 is the primary arch)
    #   revyos-trixie riscv64 : binary only            (secondary arch of v2.0; cross default already matches)
    #   revyos-sid riscv64   : all + riscv64 + source (riscv64 is the only/primary arch of v1.0)
    if ($target_dist =~ /^revyos-/) {
        if ($target_dist eq 'revyos-trixie' && $target_arch eq 'amd64') {
            $build_arch_all = 1;
            $build_source   = 1;
        } elsif ($target_dist eq 'revyos-trixie' && $target_arch eq 'riscv64') {
            $build_arch_all = 0;
            $build_source   = 0;
        } elsif ($target_dist eq 'revyos-sid') {
            $build_arch_all = 1;
            $build_source   = 1;
        }
    }
} else {
    my @opts        = ();
    my $apt_release = $target_dist;
    if ($target_dist =~ /^(.+?)-(backports|backports-sloppy|security|proposed-updates|updates)$/) {
        # autopkgtest unshare only maps -backports/-security; use the base for other variants for stability
        $apt_release = $1;
        if ($target_dist =~ /-security$/) {
            # security lives on a separate mirror; inject the full source via --add-apt-source
            push @opts, "--add-apt-source=deb $debian_security_mirror $target_dist main";
        } else {
            # backports/experimental etc. are NotAutomatic; --add-apt-release automatically
            # writes a Pin-Priority:500 baseline to neutralise it, plain --add-apt-source
            # would leave the priority too low
            push @opts, "--add-apt-release=$target_dist";
        }
    } elsif ($target_dist =~ /^(experimental|rc-buggy)$/) {
        $apt_release = 'unstable';
        push @opts, '--add-apt-release=experimental';
    }
    $autopkgtest_opts = [ @opts, '-U', '--', 'unshare', '--release', $apt_release, '--arch', $target_arch ];
}

1;
