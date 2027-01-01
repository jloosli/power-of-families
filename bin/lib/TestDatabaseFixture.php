<?php

/**
 * Sample content for the test database, by named scenario.
 *
 * Expects a loaded WordPress holding no other content. bin/lib/test-database.php
 * arranges that; go through it (or bin/seed-test-db.sh) rather than calling this
 * against a site you care about.
 */
class TestDatabaseFixture
{
    private const ROLES             = ['administrator', 'editor', 'author', 'subscriber'];
    private const STATUSES          = ['publish', 'draft', 'private'];
    private const CUSTOM_POST_TYPES = ['program', 'event', 'resource'];
    private const TAG_NAMES         = ['WordPress', 'PHP', 'JavaScript', 'CSS', 'HTML', 'Docker', 'Testing', 'Development'];

    /**
     * How many of each thing a scenario holds. The optional keys:
     *
     *   user_names, post_titles, page_titles  names for the first rows; the rest are numbered
     *   post_contents                         content by post title, where the content matters
     *   nested_categories                     put every category under the first one
     */
    private const SCENARIOS = [
        'minimal' => [
            'users'        => 1,
            'categories'   => 0,
            'tags'         => 0,
            'posts'        => 1,
            'pages'        => 1,
            'custom_posts' => 0,
            'user_names'   => ['Test User'],
            'post_titles'  => ['Test Post'],
            'page_titles'  => ['Test Page'],
        ],
        'blog' => [
            'users'        => 3,
            'categories'   => 3,
            'tags'         => 5,
            'posts'        => 5,
            'pages'        => 3,
            'custom_posts' => 0,
            'user_names'   => ['Administrator', 'Content Editor', 'Contributor'],
            'post_titles'  => [
                'Welcome to Our Blog',
                'Getting Started with WordPress',
                'PHP Best Practices',
                'JavaScript Tips and Tricks',
                'CSS Grid Layout Guide',
            ],
            'page_titles'  => ['About Us', 'Contact', 'Privacy Policy'],
        ],
        'theme' => [
            'users'        => 2,
            'categories'   => 2,
            'tags'         => 3,
            'posts'        => 3,
            'pages'        => 2,
            'custom_posts' => 2,
            'user_names'   => ['Program Director', 'Community Manager'],
            'post_titles'  => ['Family Wellness Program', 'Parenting Workshop', 'Community Support'],
            'page_titles'  => ['Our Programs', 'Get Involved'],
        ],
        'complex' => [
            'users'             => 4,
            'categories'        => 5,
            'tags'              => 8,
            'posts'             => 8,
            'pages'             => 4,
            'custom_posts'      => 3,
            'user_names'        => ['Site Administrator', 'Content Editor', 'Staff Writer', 'Community Moderator'],
            'post_titles'       => [
                'Featured Article',
                "Editor's Choice",
                'Author Spotlight',
                'Community News',
                'Event Announcement',
                'Resource Guide',
                'Tutorial Series',
                'Case Study',
            ],
            'page_titles'       => ['Home', 'About', 'Services', 'Contact'],
            'nested_categories' => true,
        ],
        'performance' => [
            'users'        => 50,
            'categories'   => 10,
            'tags'         => 20,
            'posts'        => 100,
            'pages'        => 10,
            'custom_posts' => 0,
        ],
        'security' => [
            'users'        => 2,
            'categories'   => 1,
            'tags'         => 2,
            'posts'        => 5,
            'pages'        => 2,
            'custom_posts' => 0,
            'post_titles'  => [
                'Post with <script>alert("XSS")</script>',
                "Post with SQL'; DROP TABLE posts; --",
                'Post with Special Characters: <>&"\'',
            ],
        ],
        'accessibility' => [
            'users'         => 2,
            'categories'    => 1,
            'tags'          => 2,
            'posts'         => 3,
            'pages'         => 2,
            'custom_posts'  => 0,
            'post_titles'   => [
                'Post with Alt Text Images',
                'Post with Headings Structure',
                'Post with Form Elements',
            ],
            'post_contents' => [
                'Post with Alt Text Images'    => '<img src="https://example.com/family.jpg" alt="A family reading together">',
                'Post with Headings Structure' => '<h1>Main Heading</h1><h2>Sub Heading</h2><h3>Sub Sub Heading</h3>',
                'Post with Form Elements'      => '<form><label for="email">Email</label><input type="email" id="email"></form>',
            ],
        ],
    ];

    /**
     * @return string[] Scenario names.
     */
    public static function scenarios(): array
    {
        return array_keys(self::SCENARIOS);
    }

    /**
     * @throws InvalidArgumentException If there is no such scenario.
     */
    public static function require_scenario(string $scenario): void
    {
        if (!isset(self::SCENARIOS[$scenario])) {
            throw new InvalidArgumentException(
                "Unknown scenario: $scenario. Use one of: " . implode(', ', self::scenarios())
            );
        }
    }

    /**
     * Create everything a scenario holds.
     *
     * @return array<string, int[]> Created IDs by type: users, categories, tags,
     *                              posts, pages and custom_posts.
     * @throws InvalidArgumentException If there is no such scenario.
     * @throws RuntimeException         If WordPress refuses a row.
     */
    public static function seed(string $scenario): array
    {
        self::require_scenario($scenario);

        $config        = self::SCENARIOS[$scenario];
        $previous_user = get_current_user_id();

        // WordPress strips markup it distrusts unless an administrator is saving,
        // which would defuse the security scenario.
        wp_set_current_user(1);

        try {
            $created               = [];
            $created['users']      = self::seed_users($config);
            $created['categories'] = self::seed_categories($config);
            $created['tags']       = self::seed_tags($config);
            $created['posts']      = self::seed_posts($config, $created);
            $created['pages']      = self::seed_pages($config, $created['users']);

            $created['custom_posts'] = self::seed_custom_posts($config, $created['users']);
        } finally {
            wp_set_current_user($previous_user);
        }

        return $created;
    }

    private static function seed_users(array $config): array
    {
        $ids = [];
        for ($i = 0; $i < $config['users']; $i++) {
            $name  = $config['user_names'][$i] ?? "Test User $i";
            $login = sanitize_title($name) . "_$i";
            $ids[] = self::id_or_fail("user $login", wp_insert_user([
                'user_login'   => $login,
                'user_email'   => "$login@example.com",
                'user_pass'    => wp_generate_password(),
                'display_name' => $name,
                'role'         => self::pick(self::ROLES, $i),
            ]));
        }

        return $ids;
    }

    private static function seed_categories(array $config): array
    {
        $ids = [];
        for ($i = 0; $i < $config['categories']; $i++) {
            $parent = empty($config['nested_categories']) ? 0 : ($ids[0] ?? 0);
            $ids[]  = self::create_term("Test Category $i", 'category', ['parent' => $parent]);
        }

        return $ids;
    }

    private static function seed_tags(array $config): array
    {
        $ids = [];
        for ($i = 0; $i < $config['tags']; $i++) {
            $ids[] = self::create_term(self::TAG_NAMES[$i] ?? "Test Tag $i", 'post_tag');
        }

        return $ids;
    }

    /**
     * @param array<string, int[]> $created What the scenario created so far.
     */
    private static function seed_posts(array $config, array $created): array
    {
        $ids = [];
        for ($i = 0; $i < $config['posts']; $i++) {
            $title = $config['post_titles'][$i] ?? "Test Post $i";
            $ids[] = self::create_post([
                'post_title'    => $title,
                'post_content'  => $config['post_contents'][$title] ?? "This is test post content for: $title",
                'post_status'   => self::pick(self::STATUSES, $i),
                'post_author'   => self::pick($created['users'], $i),
                // One to three of each, as far as the scenario has them.
                'post_category' => array_slice($created['categories'], 0, $i % 3 + 1),
                'tax_input'     => ['post_tag' => array_slice($created['tags'], 0, $i % 3 + 1)],
            ]);
        }

        return $ids;
    }

    private static function seed_pages(array $config, array $users): array
    {
        $ids = [];
        for ($i = 0; $i < $config['pages']; $i++) {
            $title = $config['page_titles'][$i] ?? "Test Page $i";
            $ids[] = self::create_post([
                'post_type'    => 'page',
                'post_title'   => $title,
                'post_content' => "This is test page content for: $title",
                'post_status'  => self::pick(self::STATUSES, $i),
                'post_author'  => self::pick($users, $i),
            ]);
        }

        return $ids;
    }

    private static function seed_custom_posts(array $config, array $users): array
    {
        $ids = [];
        for ($i = 0; $i < $config['custom_posts']; $i++) {
            $type  = self::pick(self::CUSTOM_POST_TYPES, $i);
            $ids[] = self::create_post([
                'post_type'    => $type,
                'post_title'   => "Test $type $i",
                'post_content' => "This is test content for: $type",
                'post_status'  => 'publish',
                'post_author'  => self::pick($users, $i),
            ]);
        }

        return $ids;
    }

    private static function create_post(array $post): int
    {
        // wp_insert_post() expects slashed data.
        return self::id_or_fail("post {$post['post_title']}", wp_insert_post(wp_slash($post), true));
    }

    private static function create_term(string $name, string $taxonomy, array $args = []): int
    {
        $term = wp_insert_term($name, $taxonomy, $args);

        return self::id_or_fail("$taxonomy $name", is_wp_error($term) ? $term : $term['term_id']);
    }

    /**
     * @param int|WP_Error $result
     */
    private static function id_or_fail(string $what, $result): int
    {
        if (is_wp_error($result)) {
            throw new RuntimeException("Could not create $what: " . $result->get_error_message());
        }

        return (int) $result;
    }

    private static function pick(array $values, int $i)
    {
        return $values[$i % count($values)];
    }
}
