import { test, expect } from '@playwright/test';

// The theme's script fills in each button's link from data WooCommerce prints
// on the page, so a WooCommerce update can leave the buttons going nowhere.
test('Learn More buttons on the Programs page link to their products', async ({
	page,
}) => {
	await page.goto('/programs/');

	const cards = page
		.locator('li.product')
		.filter({ has: page.locator('.learn-more-button') });
	await expect(cards.first()).toBeVisible();

	for (const card of await cards.all()) {
		await expect(
			card.locator('.learn-more-button a'),
			'Learn More button has no product link'
		).toHaveAttribute('href', /\?page_id=\d+$/);
	}

	const titleUrl = await cards
		.first()
		.locator('.wp-block-post-title a')
		.getAttribute('href');
	await cards.first().locator('.learn-more-button a').click();
	await expect(page).toHaveURL(titleUrl!);
});
