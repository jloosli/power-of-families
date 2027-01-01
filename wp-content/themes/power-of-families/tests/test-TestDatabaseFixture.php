<?php

/**
 * The seeding fixture behind bin/seed-test-db.sh. It lives in bin/ and is loaded
 * here only, so the PHPUnit bootstrap stays free of it.
 *
 * @package Power_Of_Families
 */

require_once dirname(__DIR__, 4) . '/bin/lib/TestDatabaseFixture.php';

class test_TestDatabaseFixture extends WP_UnitTestCase
{
    /**
     * Rows each scenario must add, by what it adds. performance is left out: it
     * differs only in size, and would double the run time of the whole suite.
     */
    public function scenario_counts(): array
    {
        $types = ['users', 'categories', 'tags', 'posts', 'pages', 'custom_posts'];

        return [
            'minimal'       => ['minimal', array_combine($types, [1, 0, 0, 1, 1, 0])],
            'blog'          => ['blog', array_combine($types, [3, 3, 5, 5, 3, 0])],
            'theme'         => ['theme', array_combine($types, [2, 2, 3, 3, 2, 2])],
            'complex'       => ['complex', array_combine($types, [4, 5, 8, 8, 4, 3])],
            'security'      => ['security', array_combine($types, [2, 1, 2, 5, 2, 0])],
            'accessibility' => ['accessibility', array_combine($types, [2, 1, 2, 3, 2, 0])],
        ];
    }

    /**
     * @dataProvider scenario_counts
     */
    public function test_scenario_adds_the_expected_rows(string $scenario, array $expected)
    {
        $before = $this->count_rows();

        $created = TestDatabaseFixture::seed($scenario);

        $added = [];
        foreach ($this->count_rows() as $type => $count) {
            $added[$type] = $count - $before[$type];
        }

        $this->assertSame($expected, $added);
        $this->assertSame($expected, array_map('count', $created));
    }

    public function test_every_other_scenario_is_covered_by_the_counts_above()
    {
        $this->assertEqualsCanonicalizing(
            [...array_keys($this->scenario_counts()), 'performance'],
            TestDatabaseFixture::scenarios()
        );
    }

    public function test_unknown_scenario_is_rejected()
    {
        $this->expectException(InvalidArgumentException::class);
        $this->expectExceptionMessage('development');

        TestDatabaseFixture::seed('development');
    }

    public function test_a_row_wordpress_refuses_stops_the_seeding()
    {
        self::factory()->user->create(['user_login' => 'test-user_0']);

        $this->expectException(RuntimeException::class);

        TestDatabaseFixture::seed('minimal');
    }

    public function test_posts_are_filed_under_seeded_terms()
    {
        $created = TestDatabaseFixture::seed('blog');

        foreach ($created['posts'] as $post_id) {
            $categories = wp_get_post_categories($post_id);
            $tags       = wp_get_post_tags($post_id, ['fields' => 'ids']);

            $this->assertNotEmpty($categories);
            $this->assertSame([], array_diff($categories, $created['categories']));
            $this->assertNotEmpty($tags);
            $this->assertSame([], array_diff($tags, $created['tags']));
        }
    }

    public function test_complex_scenario_nests_categories()
    {
        $categories = TestDatabaseFixture::seed('complex')['categories'];
        $parent     = array_shift($categories);

        $this->assertSame(0, get_category($parent)->parent);
        foreach ($categories as $category) {
            $this->assertSame($parent, get_category($category)->parent);
        }
    }

    public function test_security_scenario_stores_hostile_titles_unfiltered()
    {
        $created = TestDatabaseFixture::seed('security');

        $titles = array_map(static fn($id) => get_post($id)->post_title, $created['posts']);

        $this->assertContains('Post with <script>alert("XSS")</script>', $titles);
        $this->assertContains("Post with SQL'; DROP TABLE posts; --", $titles);
    }

    public function test_seeding_leaves_the_current_user_alone()
    {
        $user_id = self::factory()->user->create();
        wp_set_current_user($user_id);

        TestDatabaseFixture::seed('minimal');

        $this->assertSame($user_id, get_current_user_id());
    }

    private function count_rows(): array
    {
        global $wpdb;

        $posts = static fn(string $where): int => (int) $wpdb->get_var(
            "SELECT COUNT(*) FROM $wpdb->posts WHERE post_type $where"
        );
        $terms = static fn(string $taxonomy): int => (int) $wpdb->get_var(
            $wpdb->prepare("SELECT COUNT(*) FROM $wpdb->term_taxonomy WHERE taxonomy = %s", $taxonomy)
        );

        return [
            'users'        => (int) $wpdb->get_var("SELECT COUNT(*) FROM $wpdb->users"),
            'categories'   => $terms('category'),
            'tags'         => $terms('post_tag'),
            'posts'        => $posts("= 'post'"),
            'pages'        => $posts("= 'page'"),
            'custom_posts' => $posts("IN ('program', 'event', 'resource')"),
        ];
    }
}
