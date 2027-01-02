<?php

/**
 * Tests for the WooCommerce customizations.
 *
 * @package Power_Of_Families
 */
class test_WooCommerce extends WP_UnitTestCase {

    private ?\PowerOfFamilies\WooCommerce $woocommerce;

    protected function setUp(): void {
        parent::setUp();
        $this->woocommerce = new \PowerOfFamilies\WooCommerce();
        $this->woocommerce->register();
    }

    protected function tearDown(): void {
        $this->woocommerce = null;
        parent::tearDown();
    }

    public function test_confirmed_payment_completes_the_order() {
        $this->assertSame(
            'completed',
            apply_filters( 'woocommerce_payment_complete_order_status', 'processing', 1, null )
        );
    }

    /**
     * @dataProvider other_statuses
     */
    public function test_other_statuses_are_left_alone( string $status ) {
        $this->assertSame(
            $status,
            apply_filters( 'woocommerce_payment_complete_order_status', $status, 1, null )
        );
    }

    public function other_statuses(): array {
        return [
            'already completed' => [ 'completed' ],
            'held by a plugin'  => [ 'on-hold' ],
        ];
    }

    // The order-received page also renders for orders that were never paid, so
    // viewing it must not change an order.
    public function test_viewing_the_order_received_page_does_not_touch_orders() {
        $this->assertFalse( has_action( 'woocommerce_thankyou' ) );
    }
}
