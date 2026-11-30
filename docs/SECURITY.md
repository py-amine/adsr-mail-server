# ADSR Project - Security Configuration

## 1. Overview

This document describes the security mechanisms implemented
by Member 3 for the ADSR secure email server project.

The objective is to protect the mail server against:
- Brute-force authentication attacks.
- Unauthorized network access.
- Spam and unsolicited emails.
- Malicious email attachments and files.

## 2. Security Architecture

The following components were installed:

| Component | Purpose |
|---|---|
| Fail2ban | Detects repeated authentication failures and bans IP addresses |
| UFW | Controls incoming and outgoing network traffic |
| SpamAssassin | Detects spam emails |
| ClamAV | Detects viruses and malicious files |
| FreshClam | Updates antivirus databases |
| Amavis | Integrates spam and antivirus filtering with the mail server |

## 3. Fail2ban Configuration

Configuration file:
`configs/security/jail.local`

Configured protection:
- Postfix authentication failures.
- Dovecot authentication failures.
- Maximum attempts: 5.
- Detection period: 10 minutes.
- Default ban duration: 10 minutes.
- Mail-service ban duration: 1 hour.

Postfix and Dovecot jails are currently disabled because
the mail services have not yet been installed.

They must be enabled after integration with the mail server.

## 4. Firewall Configuration

Firewall tool: UFW.

The firewall rules are stored in:
`configs/security/firewall.rules`

Current status: inactive.

Firewall activation is postponed until the final network
architecture and required services are confirmed.

Required ports must be reviewed before activation:
- 25: SMTP
- 53: DNS, if this server provides DNS
- 143: IMAP, if required
- 587: SMTP submission
- 993: IMAPS
- 22: SSH, if SSH administration is enabled

## 5. Spam Protection

Software: SpamAssassin 4.0.0.

Service: spamd.

The service was verified as active.

### GTUBE test

A harmless standardized GTUBE test email was processed.

Result:

- Spam flag: YES
- Spam score: 1001.5
- Required score: 5.0
- Detected rule: GTUBE

Conclusion: SpamAssassin successfully detected the test message.

## 6. Antivirus Protection

Software: ClamAV 1.5.4.

Services:
- clamav-daemon
- clamav-freshclam

Both services were verified as active.

### EICAR test

The harmless EICAR antivirus test signature was scanned.

Result:

`Eicar-Test-Signature FOUND`

Conclusion: ClamAV successfully detected the test signature.

## 7. Amavis

Amavis was installed and configured with the hostname:

`adsr.fssm.ma`

The Amavis service is active.

Full email-filtering integration with Postfix remains pending.

## 8. Deployment Script

Main script:

`scripts/03_setup_security.sh`

The script:
1. Checks required configuration files.
2. Verifies Fail2ban and UFW installation.
3. Installs the Fail2ban configuration.
4. Validates the configuration.
5. Restarts Fail2ban.
6. Checks the content-filtering services.
7. Keeps UFW inactive pending network review.

The script was executed successfully.

## 9. Current Limitations

- Postfix and Dovecot are not yet installed on this machine.
- Mail-related Fail2ban jails are disabled.
- UFW has not been activated.
- Amavis has not yet been tested through a real incoming email.
- A real IP-ban demonstration remains pending.

## 10. Integration Requirements

After integration with the mail server:

1. Confirm Postfix and Dovecot log locations.
2. Enable the corresponding Fail2ban jails.
3. Verify authentication-failure detection.
4. Integrate Amavis with Postfix.
5. Test spam and antivirus filtering through email.
6. Finalize and activate UFW rules according to the network design.

## 11. Conclusion

The security components have been installed and independently tested.

SpamAssassin successfully detected the GTUBE test message,
and ClamAV successfully detected the EICAR test signature.

Fail2ban is configured and running, while mail-specific
protection awaits integration with Postfix and Dovecot.

The implementation provides the security foundation
for the ADSR email server.
