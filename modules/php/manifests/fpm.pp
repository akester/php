# Install PHP-FPM
# @param version Version to install
class php::fpm (
  String $version = '8.4'
) {
  include base::base

  exec { 'download-fpm-apt-key':
    command => 'wget -O /usr/share/keyrings/sury-keyring.gpg https://packages.sury.org/php/apt.gpg',
    path    => '/usr/bin',
    creates => '/usr/share/keyrings/sury-keyring.gpg',
    require => [
      Package['wget']
    ],
  }

  # sury_mirror is set as an external fact by the packer build to use the local apt cache
  apt::source { 'sury-php':
    comment  => 'Sury PHP Packages',
    location => pick($facts['sury_mirror'], 'http://packages.sury.org/php/'),
    release  => $facts['os']['distro']['codename'],
    repos    => 'main',
    keyring  => '/usr/share/keyrings/sury-keyring.gpg',
    include  => {
      'src' => false,
      'deb' => true,
    },
    require  => [
      Exec['download-fpm-apt-key']
    ],
  }

  package { "php${version}-fpm":
    ensure  => 'present',
    require => [
      Apt::Source['sury-php']
    ],
  }

  $packages = [
    "php${version}",
    "php${version}-mysql",
    "php${version}-cli",
    "php${version}-gd",
    "php${version}-mbstring",
    "php${version}-zip",
    "php${version}-curl",
    "php${version}-xml",
    "php${version}-bcmath",
    "php${version}-gmp",
    "php${version}-common",
    "php${version}-sqlite",
    "php${version}-intl",
    "php${version}-pgsql",
    'php-pear',
    'composer',
  ]
  package { $packages:
    ensure  => 'present',
    require => [
      Package["php${version}-fpm"]
    ],
  }

  if versioncmp($version, '8.5') < 0 {
    package{ "php${version}-opcache":
      ensure  => 'present',
      require => [
        Package["php${version}-fpm"]
      ]
    }
  }

  # Add some base config files
  file { "/etc/php/${version}/fpm/php.ini":
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    source  => 'puppet:///modules/php/php.ini',
    require => [
      Package["php${version}-fpm"]
    ],
  }
  file { "/etc/php/${version}/fpm/pool.d/www.conf":
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    source  => 'puppet:///modules/php/www.conf',
    require => [
      Package["php${version}-fpm"]
    ],
  }
  file { "/etc/php/${version}/fpm/php-fpm.conf":
    owner   => 'root',
    group   => 'root',
    mode    => '0644',
    content => template('php/php-fpm.conf.erb'),
    require => [
      Package["php${version}-fpm"]
    ],
  }
}
