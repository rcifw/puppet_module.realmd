# == Class realmd::sssd::config
#
# This class is called from realmd for SSSD service configuration.
#
class realmd::sssd::config {

  if $realmd::manage_sssd_config {
    $_sssd_config = $::realmd::sssd_config

    # From EL10 (SSSD 2.10+), SSSD runs as the unprivileged 'sssd' user and sssd.service resets
    # /etc/sssd to root:sssd, group readable (ExecStartPre) every time it starts.  Enforcing
    # root:root 0600 there makes Puppet and SSSD fight over the file: each run "corrects" it,
    # which restarts SSSD, which puts the ownership back.
    $_sssd_runs_unprivileged = $facts['os']['family'] == 'RedHat' and versioncmp($facts['os']['release']['major'], '10') >= 0

    $_default_group = $_sssd_runs_unprivileged ? {
      true    => 'sssd',
      default => 'root',
    }
    $_default_mode = $_sssd_runs_unprivileged ? {
      true    => '0640',
      default => '0600',
    }

    file { $::realmd::sssd_config_file:
      content => template('realmd/sssd.conf.erb'),
      owner   => 'root',
      group   => pick($::realmd::sssd_config_file_group, $_default_group),
      mode    => pick($::realmd::sssd_config_file_mode, $_default_mode),
      notify  => Exec['force_config_cache_rebuild'],
    }

    exec { 'force_config_cache_rebuild':
      path        => '/usr/bin:/usr/sbin:/bin',
      command     => "rm -f ${::realmd::sssd_config_cache_file}",
      refreshonly => true,
    }
  }

}
