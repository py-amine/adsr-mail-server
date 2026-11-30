<?php
$config = [];
$config['db_dsnw'] = 'sqlite:////var/lib/roundcube/db/sqlite.db?mode=0646';
$config['imap_host'] = '127.0.0.1:143';
$config['smtp_host'] = '127.0.0.1:587';
$config['smtp_user'] = '%u';
$config['smtp_pass'] = '%p';
$config['mail_domain'] = 'adsr.fssm.ma';
$config['product_name'] = 'FSSM ADSR Webmail';
$config['des_key'] = 'AdsrFssm2026MailKey24Chr';
$config['plugins'] = ['archive', 'zipdownload'];
