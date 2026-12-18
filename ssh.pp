class { 'php::fpm':
  version => '8.6',
}

include ssh::ssh
