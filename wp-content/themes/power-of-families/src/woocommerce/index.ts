/**
 * Adds link to the learn more button on product archive pages.
 * IMPORTANT: In order for this to work, a button with class "learn-more-button"
 * must be added to the Product Template on the landing page for the store
 */

const context = 'data-wp-context';

/**
 * Reads the product ID from a card's context. WooCommerce 11 puts a namespace
 * in front of the JSON (`woocommerce/products::{"productId":1}`); earlier
 * versions print the JSON alone.
 */
function getProductId(contextValue: string): number | undefined {
	try {
		return JSON.parse(contextValue.replace(/^[\w/-]+::/, ''))?.productId;
	} catch {
		return undefined;
	}
}

function addLinkToLearnMoreButton() {
	document.addEventListener('DOMContentLoaded', () =>
		setTimeout(() => addLinks())
	);
}
function addLinks() {
	document.querySelectorAll('.learn-more-button').forEach((theDiv) => {
		const productString = theDiv
			.closest(`[${context}]`)
			?.getAttribute(context);
		if (!productString) return;
		const productId = getProductId(productString);
		if (!productId) return;
		const theButton = theDiv.querySelector('a');
		if (!theButton) return;
		theButton.setAttribute('href', `/?page_id=${productId}`);
	});
}

export { addLinkToLearnMoreButton };
