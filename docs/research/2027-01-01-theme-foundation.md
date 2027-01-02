# Which theme foundation fits this site?

Research for [#115](https://github.com/jloosli/power-of-families/issues/115), part of the map in
[#114](https://github.com/jloosli/power-of-families/issues/114). Checked 2027-01-01. This recommends; the decision belongs to another ticket.

## Short answer

**Recommendation: a standalone classic theme**, made by turning the current child theme into its own theme. Keep the page markup and CSS class names it has today, and add a small `theme.json` as a separate, tested step.

- **Same look for the least work.** The existing CSS targets Genesis class names. A classic theme can print the same markup; a block theme cannot without rewriting most of it.
- **The store keeps working the way it does now.** The theme's WooCommerce code is PHP hooks, which classic templates still run.
- **CI needs nothing extra.** The whole theme is in this repo.
- **The editor keeps the Menus and Widgets screens.** The homepage sections move out of PHP into page content.

Genesis is not an emergency. It is still patched and can be downloaded without an account. The case for leaving is that it gets only small fixes, and that this theme uses a small part of it.

The main cost is that we would own about ten templates Genesis now provides, including their accessibility and markup.

## Comparison

|                   | Standalone classic + `theme.json`                                  | Block theme (own, or child of a default)                                          | Another classic parent                            | Stay on Genesis                                                |
| ----------------- | ------------------------------------------------------------------ | --------------------------------------------------------------------------------- | ------------------------------------------------- | -------------------------------------------------------------- |
| **Maintenance**   | Ours. Depends only on core's classic theme APIs                    | Ours, on the path core invests in most. A child also follows its parent's changes | Varies by vendor                                  | Fixes only, see below                                          |
| **CI install**    | In the repo                                                        | In the repo; a parent is a free wordpress.org download                            | Free wordpress.org download                       | Possible without an account, but only from an unversioned link |
| **WooCommerce**   | PHP templates and hooks; block checkout also works as page content | Block templates; hooks run partly through a compatibility layer                   | PHP templates and hooks                           | As today, through an extra plugin                              |
| **Same look**     | Best: same markup, same CSS                                        | Hardest: new markup for header, menus, archives, products                         | Medium: replace the parent's markup or restyle it | No change                                                      |
| **Old content**   | Same filters as today                                              | Same filters, new wrapper styles to check                                         | Same filters, parent styles to override           | No change                                                      |
| **Editor safety** | Good, with the homepage moved into a page                          | Most flexible, and the most that can be broken                                    | Good, but adds the parent's own options           | Homepage sections still need a developer                       |

## Maintenance

**Genesis.** The [official changelog](https://studiopress.github.io/genesis/changelog/) shows:

- 3.6.2 (2026-03-31): fixes for WordPress 7.0 and PHP 8.5.
- 3.6.1 (2025-10-23): a security fix, CVE-2025-10737.
- 3.6.0 (2025-03-20), 3.5.0 (2024-01-22) and 3.4.0 (2022-09-06): mostly compatibility fixes.

No entry mentions WordPress 7.1 or [7.2, released 2026-12-08](https://wordpress.org/download/releases/). I found no end-of-life notice and no current roadmap. The newest staff statement I found is a [2021 forum reply](https://studiopress.community/topic/questions-about-genesis-framework-and-upcoming-block-theme/) saying the framework would keep being updated, while site-editing work would go into other products. _Inference: Genesis is in maintenance mode, and could stay there for years._

**WordPress core.** Every theme bundled with 7.2 is a block theme. The new default, [Ipsum](https://wordpress.org/documentation/article/ipsum/), requires WordPress 7.2, so it cannot run on production's 6.8 today. Classic themes still get [Widgets](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/functions.php#L5665-L5680), [Menus and the Customizer](https://github.com/WordPress/WordPress/blob/7.2/wp-admin/menu.php#L228-L262) in 7.2. I found no plan to remove them. _Inference: classic themes are safe for years, but new core features arrive for block themes first._

**Other classic parents**, from the wordpress.org theme API on 2027-01-01:

| Theme                                                              | Version | Last release |
| ------------------------------------------------------------------ | ------- | ------------ |
| [Storefront](https://wordpress.org/themes/storefront/)             | 4.6.2   | 2025-12-09   |
| [GeneratePress](https://wordpress.org/themes/generatepress/)       | 3.6.1   | 2025-12-01   |
| [Kadence](https://wordpress.org/themes/kadence/)                   | 1.6.0.2 | 2026-12-04   |
| [Blocksy](https://wordpress.org/themes/blocksy/)                   | 2.1.67  | 2026-12-29   |
| [Twenty Twenty-One](https://wordpress.org/themes/twentytwentyone/) | 2.9     | 2026-08-19   |

Storefront is WooCommerce's own classic theme. Its [repository](https://github.com/woocommerce/storefront) is active, but recent commits are mostly dependency and CI upkeep. Any of these would swap one parent's markup and update schedule for another's.

## CI install

- **Genesis:** it is not on wordpress.org. The [official download page](https://www.studiopress.com/get-genesis/) links to a zip that answered a header request with `genesis.3.6.2.zip`, with no login or payment. The link names no version, so CI could not pin one. Genesis is GPL-2.0-or-later (stated in its `style.css`), so committing a copy is also an option; we would then own its updates.
- **Today:** this repo copies Genesis from a site backup (`setup:sync-themes` in [package.json](../../package.json)), and PHPUnit uses [stubs](../../wp-content/themes/power-of-families/tests/stubs/GenesisStubs.php) in its place.
- **wordpress.org themes:** pinned zips, such as `downloads.wordpress.org/theme/storefront.4.6.2.zip`, download without an account.
- **Standalone theme:** nothing to install.

## WooCommerce

**What production uses.** The public cart page prints the classic cart markup, not the Cart block. An empty cart redirects away from checkout, so I could not see which checkout is live. The theme's code only makes sense with the classic one.

**Block checkout does not need a block theme.** New stores get the Cart and Checkout blocks as [page content](https://github.com/woocommerce/woocommerce/blob/11.4.2/plugins/woocommerce/includes/class-wc-install.php#L1190-L1207) on any theme. So the theme choice and the checkout choice are separate.

**Moving to block checkout would break this theme's checkout changes.** WooCommerce says the old `checkout_fields` approach [intentionally does not work there](https://developer.woocommerce.com/docs/block-development/extensible-blocks/cart-and-checkout-blocks/removing-checkout-fields/), and discourages removing fields. This theme removes almost every billing field. Also affected: the "Returning Member?" text and the account note, whose hooks exist only in the [classic](https://github.com/woocommerce/woocommerce/blob/11.4.2/plugins/woocommerce/templates/checkout/form-login.php) [templates](https://github.com/woocommerce/woocommerce/blob/11.4.2/plugins/woocommerce/templates/checkout/form-checkout.php).

**Product and shop pages.**

- In a classic theme, the PHP templates and their hooks run as now. WooCommerce [recommends hooks over template copies](https://developer.woocommerce.com/docs/theming/theme-development/classic-theme-developer-handbook/).
- In a block theme, those pages become block templates. A [compatibility layer](https://developer.woocommerce.com/docs/theming/block-theme-development/migrating-from-classic-to-block-themes/) runs many old hooks, but WooCommerce warns their position can change and asks for each to be tested. The product-page rearranging in [WooCommerce.php](../../wp-content/themes/power-of-families/inc/PowerOfFamilies/WooCommerce.php) is the risky part.

**Genesis Connect for WooCommerce** goes away with Genesis: it [stops if Genesis is missing](https://github.com/studiopress/genesis-connect-woocommerce/blob/develop/genesis-connect-woocommerce.php). Today it supplies the product, shop and category templates. It is also what declares WooCommerce support, because the theme's own declaration does not work (see [Found along the way](#found-along-the-way)). The new theme must declare it.

## Look and classic-editor content

- **CSS:** about 2,870 lines, written against Genesis classes such as `site-inner`, `content-sidebar-wrap`, `nav-primary` and `genesis-nav-menu`. The mobile menu script also looks for `nav.nav-primary`. Keeping those names keeps the look.
- **Classic-editor posts:** these are plain HTML passed through `the_content`. Classic templates do that, and so does the block theme's [Post Content block](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/blocks/post-content.php#L40-L75), which also keeps the `entry-content` class. So old posts should render in either. In a block theme, its layout rules also apply to that content, so floated images and widths need checking.
- **`theme.json` is not neutral.** Adding it to a classic theme makes core:
    - drop the [default button and file styles](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/script-loader.php#L3815-L3828);
    - drop wrapper elements around [Group blocks and aligned images](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/block-supports/layout.php#L1550-L1640);
    - turn on [block template editing](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/theme-templates.php#L138-L142), which should be switched off with `remove_theme_support( 'block-templates' )`.

    The homepage already uses blocks, so add `theme.json` on its own and compare screenshots before and after.

## What the editor can change safely

**Today.** The homepage is a page using the [front-page.php](../../wp-content/themes/power-of-families/front-page.php) template. Its body is editable blocks, but the hero, the category tiles and the assessment banner are hardcoded in PHP. Nobody can change those without a developer.

**Permissions matter in every option.** The built-in Editor role [lacks `edit_theme_options`](https://wordpress.org/documentation/article/roles-and-capabilities/), which Menus, Widgets and the Site Editor all need. Granting it opens different things:

|                           | Classic theme                         | Block theme                                   |
| ------------------------- | ------------------------------------- | --------------------------------------------- |
| **Menus**                 | Menus screen                          | Navigation block in the Site Editor           |
| **Sidebars**              | Widgets screen                        | Template parts in the Site Editor             |
| **Also exposed**          | Customizer, Fonts, Design or Patterns | Every template and the site-wide styles       |
| **Can the layout break?** | Hard to: the structure is in PHP      | Yes, unless locked down; changes can be reset |

**Limits of locking.** [Content-only editing](https://developer.wordpress.org/block-editor/how-to-guides/curating-the-editor-experience/block-locking/) hides layout tools, and [WordPress 7.0 made it the default](https://make.wordpress.org/core/2026/03/15/pattern-editing-in-wordpress-7-0/) for more patterns and template parts. Both pages also describe a button that lets the user leave that mode. It prevents accidents; it is not a permission.

**Suggested setup for the classic theme:**

- **Homepage:** move the three PHP sections into the page as content-only patterns.
- **Sidebar:** keep widget areas. The pages I sampled use only Search, Image and Text widgets, all from core. A synced pattern is an alternative that needs [only post-editing rights](https://github.com/WordPress/WordPress/blob/7.2/wp-includes/post.php#L307-L358).
- **Menus:** keep the three menu locations.

## What replaces each Genesis hook and function

From every `genesis` reference in the theme's PHP. Core functions are linked once in the [theme handbook](https://developer.wordpress.org/themes/classic-themes/). The last column applies only if a block theme is chosen.

| Used today                                                                                                 | Where                             | Standalone classic theme                                                                                                         | Block theme                                   |
| ---------------------------------------------------------------------------------------------------------- | --------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------- |
| `genesis()`                                                                                                | front-page, 404, pagewithcategory | `get_header()`, the loop, `get_sidebar()`, `get_footer()`                                                                        | HTML templates                                |
| `lib/init.php`, `genesis_get_config()`                                                                     | ThemeBootstrap                    | Remove; call `add_theme_support()` directly                                                                                      | Mostly `theme.json`                           |
| `genesis-structural-wraps`                                                                                 | ThemeBootstrap                    | `<div class="wrap">` in the templates                                                                                            | Group blocks                                  |
| `genesis-menus`                                                                                            | theme-supports                    | `register_nav_menus()` with the same three names                                                                                 | Navigation blocks                             |
| `genesis-footer-widgets`                                                                                   | theme-supports                    | `register_sidebar()` if still wanted; hidden on the pages I sampled                                                              | Footer template part                          |
| `genesis-responsive-viewport`                                                                              | theme-supports                    | Viewport tag in `header.php`                                                                                                     | Core prints it                                |
| `genesis-connect-woocommerce`                                                                              | theme-supports                    | `add_theme_support( 'woocommerce' )` and two wrapper hooks                                                                       | Not needed                                    |
| `genesis_header_right`, `genesis_after_header` + `genesis_do_nav`                                          | NavCustomizations                 | `wp_nav_menu()` in `header.php`                                                                                                  | Navigation block                              |
| `genesis_nav_items`                                                                                        | NavCustomizations                 | Remove. Genesis applies it only in deprecated code; `wp_nav_menu_items` already does the work                                    | Neither filter runs; use login/account blocks |
| `genesis_before_header` (login bar)                                                                        | SiteChrome                        | Call it in `header.php`                                                                                                          | Shortcode or small block                      |
| `genesis_footer`, `genesis_do_footer`                                                                      | SiteChrome, NavCustomizations     | Footer menu and copyright in `footer.php`                                                                                        | Footer template part                          |
| `genesis_register_sidebar()`, `genesis_widget_area()`, `genesis_before_content`                            | HomepageWidgets                   | Probably delete; see below. Otherwise `register_sidebar()` and `dynamic_sidebar()`                                               | Patterns                                      |
| `genesis_after_header` (homepage sections)                                                                 | front-page                        | Blocks in the homepage's content                                                                                                 | Same                                          |
| `genesis_post_info` and its shortcodes                                                                     | PostDisplay                       | Byline template part: `the_author_posts_link()`, `get_the_date()`, `comments_popup_link()`, `the_category()`, `edit_post_link()` | Post author, date, terms blocks               |
| `genesis_entry_footer` + `genesis_post_meta`                                                               | PostDisplay                       | Nothing; the theme only removes it                                                                                               | Nothing                                       |
| `genesis_entry_header` (avatar)                                                                            | PostDisplay                       | `get_avatar()` in the single template                                                                                            | Avatar block                                  |
| `genesis_entry_content`, `genesis_do_post_image`                                                           | PostDisplay                       | `the_post_thumbnail()` above the title in archives                                                                               | Featured Image block                          |
| `genesis_after_entry`, `genesis_do_author_box_single`, `get_the_author_genesis_author_box_single`          | PostDisplay                       | Author box template part, same classes                                                                                           | Author blocks                                 |
| `genesis_pre_get_option_site_layout`, `__genesis_return_full_width_content`                                | SharingControls                   | No sidebar on products, plus a `full-width-content` body class                                                                   | Template without a sidebar                    |
| `genesis_loop`, `genesis_do_loop`, `genesis_html5()`                                                       | 404                               | Plain `404.php`                                                                                                                  | `404.html`                                    |
| `genesis_after_endwhile`, `genesis_posts_nav`, `genesis_after_entry_content`, `genesis_get_custom_field()` | pagewithcategory                  | `get_post_meta()` in a page template, if the template stays                                                                      | Query block                                   |

**Genesis behavior the code relies on without naming it**, from reading its source:

- Templates for posts, pages, archives and search, plus comments, pagination, archive headings and skip links.
- Dropdown menu scripts and body classes for layout.
- Per-page, per-category and per-author layout choices, and other per-page Genesis settings such as hidden titles.
- Header and footer scripts saved in Genesis settings. **Check these before switching:** analytics or verification tags stored there would silently stop.
- Three widgets (Featured Posts, Featured Page, User Profile). Any in use would disappear.

## Found along the way

- **Some theme supports are never registered.** [theme-supports.php](../../wp-content/themes/power-of-families/config/theme-supports.php) lists `woocommerce`, `custom-background`, `genesis-connect-woocommerce` and `genesis-responsive-viewport` as plain values, but [the loop](../../wp-content/themes/power-of-families/inc/PowerOfFamilies/ThemeBootstrap.php) passes each item's key as the feature name. For these, the key is a number.
- **The homepage widget areas look unused.** They print only when `is_home()` is true, which it is not on a static homepage. They could still appear on a separate posts page.

## What would change this recommendation

- **To a block theme:** a redesign comes into scope, the editor wants to change headers, footers and templates, or the store moves to block checkout and block product pages anyway. Starting classic does not block this. Core lets classic themes adopt [block template parts](https://make.wordpress.org/core/2022/10/04/block-based-template-parts-in-traditional-themes/) one at a time.
- **To staying on Genesis:** the settings check finds heavy use of per-page layouts or Genesis widgets, or there is no time for template work. In that case, have CI use a committed copy.
- **To another parent:** we decide we do not want to own templates, and accept visible differences.

## Not verified

- Which checkout is live, and how product pages and gated pages look. I made only logged-out requests to a few public pages.
- Genesis settings, per-page layouts, widgets and the editor's role in the production database.
- Genesis on WordPress 7.1 or 7.2. Its changelog does not mention them, and I did not test.
- Any rendering claim by running it. These come from reading source and documentation. Core was read at 7.2 and WooCommerce at 11.4.2; production's core is older, and I did not confirm its WooCommerce version.
- Effort. I have no measured basis for an estimate.
