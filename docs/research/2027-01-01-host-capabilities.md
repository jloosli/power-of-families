# What the host allows for staging, updates and rollback

Research for [#117](https://github.com/jloosli/power-of-families/issues/117), checked 2027-01-01 against
public documentation only. Nobody logged in to the host or production. "Inference" marks my reasoning;
everything else is linked to its source.

## Short answer

Tiger Technologies supports what the update process needs: SSH with keys, WP-CLI, and nightly backups with
free self-service restores. It has no one-click staging feature, and its one-click restore is all or nothing.

| Need               | Host support                                                                                                     |
| ------------------ | ---------------------------------------------------------------------------------------------------------------- |
| Staging copy       | Do it yourself, or staff copy it (first copy free). No documented refresh.                                       |
| WP-CLI over SSH    | Both supported. Actions already deploys over SSH; WP-CLI from Actions is untested.                               |
| Backups            | Nightly, kept up to about 200 days. Files and databases are stored separately, but one-click restore takes both. |
| Roll back a plugin | No host feature. Replace the plugin's files over SSH and leave the database alone.                               |
| Automatic updates  | The host recommends turning them on for everything, which conflicts with this map's "checks first" rule.         |

**Recommendation, for the maintainer to decide:**

1. Test updates on a disposable copy in CI or locally, not on permanent hosted staging. Use hosted staging
   at most once, to rehearse the theme cutover.
2. Apply updates from GitHub Actions with WP-CLI over SSH, one plugin at a time.
3. Before each update, record the installed version and keep that plugin's old files. If the update fails,
   put them back.
4. Treat a database restore as a last resort. It loses orders and can charge subscribers twice.
5. Let one system own plugin updates. If Actions does it, turn off WordPress auto-updates for those plugins.

## Staging

- **No built-in staging is documented.** The [testing page](https://support.tigertech.net/test-wordpress) offers a second WordPress
  in a directory, a plugin such as WP Staging, or a copy made by staff. The installer can also use a
  [subdomain](https://support.tigertech.net/subdomains); subdomains are free and unlimited.
- **Cost.** Staff waive the fee for an account's first copy, which
  [may take up to one business day](https://support.tigertech.net/test-wordpress). Later copies count as a paid migration, listed at
  [$50 per site](https://support.tigertech.net/wordpress-migrate-paid). Confirm that price for a same-account copy.
- **WP Staging.** The free version [clones into a subdirectory](https://wordpress.org/plugins/wp-staging/).
  Pushing staging back to live is a [Pro feature](https://wp-staging.com/docs/copy-staging-site-to-live-site/),
  and its vendor warns that a pushed table can replace newer live data.
- **Refresh.** No refresh process is documented. Inference: each refresh is a new copy.
- **Isolation.** A separate [add-on domain](https://support.tigertech.net/additional-hosting) costs $16.92 a year for a .com and has its
  own files and databases, but shares the plan's resource limits.
- **The host's own view** is that a full copy is often
  [more trouble than it is worth](https://support.tigertech.net/test-wordpress) for routine updates.

A full copy would hold real customer data, so it needs access control, sandbox payment keys and blocked email.
WooCommerce Subscriptions [stops automatic renewals and its own emails](https://woocommerce.com/document/subscriptions/subscriptions-handles-staging-sites/)
when the site's host or path differs from the live one. Checkout still works on the copy, and other plugins
can still send email. Never copy the staging database over production.

## WP-CLI, SSH and GitHub Actions

- SSH is [included in every plan](https://www.tigertech.net/plans.shtml), and
  [key logins](https://support.tigertech.net/ssh-users) are supported. Keys can be limited by source address.
- WP-CLI is installed. The host's own instructions use it for
  [scheduled tasks](https://support.tigertech.net/wordpress-cron) and [moving a site](https://support.tigertech.net/move-wordpress). Its version is not documented.
- [deploy.yml](../../.github/workflows/deploy.yml) already sends the theme from Actions over SSH. I found no
  host policy against automated SSH. The [shell policy](https://support.tigertech.net/shell) bans unrelated software and background programs.
- Limiting a key to GitHub's addresses is not practical. GitHub's published ranges
  [also cover unrelated customers](https://docs.github.com/en/actions/reference/runners/github-hosted-runners),
  and it advises against allowlisting them.

**The HTTP 403.** The host documents several filters: [blocked user agents](https://support.tigertech.net/error-blocked-user-agents),
[blocked robot addresses](https://support.tigertech.net/automated-bot-blocking) and a
[web application firewall](https://support.tigertech.net/wordpress-keep-secure). None mentions GitHub Actions, so the cause is unknown.
Site owners can override only the user-agent filter from that page. Until support answers, do not plan on
browser tests from Actions against production or hosted staging. Checks run on the server over SSH are an
alternative (inference, untested).

## Backups and restores

From the [backup policy](https://support.tigertech.net/backups) unless linked otherwise:

- **Retention.** The host tries to keep 10 daily, 10 weekly and 4 monthly backups, the oldest 178 to 207 days
  old. It does not guarantee them, and any backup can be deleted to make room.
- **Extra backup.** The control panel can make one on demand, in "a few minutes". No command or API for this is
  documented, so an unattended workflow cannot count on it.
- **One-click restore.** It restores all website files and databases together. Email is not touched.
- **Separate restore.** Backups are readable over SSH and SFTP. Each database is its own dump file, which can be
  [restored alone](https://support.tigertech.net/mysql-backups), replacing that database's current contents.
- **Staff restores.** One free per 12 months on Basic and Plus, two on Business, then $25, then $50 each. The fee
  is waived when the restore only fixes an update made from the WordPress Updates screen. Whether WP-CLI updates
  qualify is not stated.
- **Point in time.** Staff can [usually restore a database to any moment](https://support.tigertech.net/mysql-backups) in the last seven
  days. It is slow, manual and usually costs extra.
- **Restore time.** Not documented.

## Rolling back one plugin

Replacing only the plugin's files keeps every order, because orders are in the database.

- **WordPress.org plugins:** [`wp plugin install <slug> --version=<old> --force`](https://developer.wordpress.org/cli/commands/plugin/install/)
  overwrites the installed version.
- **Paid plugins:** `--version` fetches from WordPress.org, so it does not cover them. Put back a copy of the
  plugin's directory saved just before the update, or take it from the nightly backup. Inference: a temporary
  copy of one directory is a deployment step, not the second backup system the map rules out.

This is only safe while the old code can read the current database:

- WooCommerce says the [database schema often changes between versions](https://woocommerce.com/document/installing-uninstalling-woocommerce/#revert-to-previous-version).
  It says to revert only on staging, with a matching database backup. Its database update can be a
  [separate step](https://woocommerce.com/document/how-to-update-woocommerce/#database-update-notices) after the
  files change. Inference: check the site before running that step, while going back is easier.
- Restoring an old database loses orders, accounts and subscriptions made since the backup. A renewal that was
  pending in the backup can run again and
  [charge the customer twice](https://woocommerce.com/document/subscriptions/restore-backup-subscriptions/).

Inference: for WooCommerce, Subscriptions, payments and Groups, plan to fix forward once their database has
changed. This supports the map's one-click approval for them.

## PHP, caching and automatic updates

**PHP.** Versions [7.2 to 8.5](https://support.tigertech.net/php-version) are available, chosen in the control panel. PHP 8.4 is the
default for new accounts. PHP ends security support for 8.4 on
[2028-12-31](https://www.php.net/supported-versions.php), and the host supports versions for two more years.
One directory can use a different version for testing, but runs slower.

**Caching.**

- [OPcache](https://support.tigertech.net/fastcgi) is on by default. The host's [sample 8.4 settings](https://example.com.customers.tigertech.net/phpinfo-8.4/)
  check files for changes on every request, so new plugin files should take effect at once (inference; the
  site may override this).
- The host recommends [WP Super Cache](https://support.tigertech.net/wp-super-cache) and
  [advises against a persistent object cache](https://support.tigertech.net/wordpress-performance) for most sites. I found no
  server-level page cache documented.
- The September 2025 site copy contains WP Super Cache. If it is active, clear it after an update, or checks as a
  logged-out visitor may see old pages (inference).

**Automatic updates.**

- The host [recommends auto-updates](https://support.tigertech.net/wordpress-updates) for all plugins and themes. I found no statement that
  it updates customers' plugins or WordPress itself.
- WordPress can undo a failed plugin auto-update, but it only
  [requests the homepage and looks for a fatal error](https://make.wordpress.org/core/2024/04/19/merge-proposal-rollback-auto-update/).
  Inference: a broken checkout or member page would pass. The proposal covers auto-updates, so do not expect the
  same protection from WP-CLI updates.
- WordPress installs [minor core releases automatically by default](https://developer.wordpress.org/advanced-administration/upgrade/upgrading/#core-updates).
  Major ones depend on the site's settings, which need checking before the 7.x decision.

**Host monitoring.** The host loads each site's home page several times a day, and
[staff fix new errors](https://support.tigertech.net/wordpress-updates). It also
[checks WordPress core files several times a day](https://support.tigertech.net/wordpress-keep-secure), with a person reviewing every
change. Inference: a staff fix could change production outside this repo.

## Only support can answer

1. Why do GitHub Actions runners get a 403, and can this site be exempted?
2. Is scheduled WP-CLI over SSH from GitHub Actions acceptable?
3. How long does a full restore of this site take, and is the site offline meanwhile?
4. Can an on-demand backup be started from the shell?
5. What does a second or later staging copy on the same account cost?
6. Does the free-restore rule for updates cover WP-CLI updates?
7. Do staff ever update or roll back plugins or WordPress without asking?

## Only the account or server can answer

The hosting plan, WP-CLI version, current auto-update settings, whether WP Super Cache is active, any PHP
overrides, and where plugin files sit inside a backup.
