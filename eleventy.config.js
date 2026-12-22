import syntaxHighlight from "@11ty/eleventy-plugin-syntaxhighlight";
import { eleventyImageTransformPlugin } from "@11ty/eleventy-img";

export default function (eleventyConfig) {
    // Copy the contents of the `assets` folder to the output folder
	// For example, `./public/css/` ends up in `_site/css/`
    eleventyConfig.addPassthroughCopy("src/assets/css/");
	eleventyConfig.addPassthroughCopy("src/assets/*.pdf");
	eleventyConfig.addPassthroughCopy("src/assets/images/favicon.png");
	eleventyConfig.addPassthroughCopy("src/assets/images/logo-*.png");
	eleventyConfig.addPassthroughCopy("src/assets/images/og.png");
	eleventyConfig.addPassthroughCopy("src/assets/images/logos/*.svg");

    // Watch content images for the image pipeline.
	eleventyConfig.addWatchTarget("content/**/*.{svg,webp,png,jpeg}");

    eleventyConfig.addPlugin(syntaxHighlight);

    // Image optimization: https://www.11ty.dev/docs/plugins/image/#eleventy-transform
	eleventyConfig.addPlugin(eleventyImageTransformPlugin, {
		// File extensions to process in _site folder
		extensions: "html",

		// Output formats for each image.
		formats: ["avif", "webp", "auto"],

		// widths: ["auto"],

		defaultAttributes: {
			// e.g. <img loading decoding> assigned on the HTML tag will override these values.
			loading: "lazy",
			decoding: "async",
		}
	});

    return {
        dir: {
            input: "src",
            data: "_data",
            includes: "_includes",
            layouts: "_layouts"
        }
    };
};