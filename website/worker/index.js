export default {
  async fetch(request, env) {
    if (env.ASSETS?.fetch) {
      const response = await env.ASSETS.fetch(request);
      const url = new URL(request.url);
      const contentType = response.headers.get("content-type") || "";
      if ((url.pathname === "/" || url.pathname === "/index.html") && contentType.includes("text/html")) {
        const socialImage = `${url.origin}/assets/og.png`;
        return new HTMLRewriter()
          .on("head", {
            element(head) {
              head.append(`<meta property="og:image" content="${socialImage}"><meta name="twitter:image" content="${socialImage}">`, { html: true });
            },
          })
          .transform(response);
      }
      return response;
    }
    return new Response("ibar_new website assets are unavailable", { status: 503 });
  },
};
