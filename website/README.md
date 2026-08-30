# ibar_new website

产品网站采用原生 HTML、CSS 和少量 JavaScript，不依赖前端框架。

```bash
npm run build
python3 -m http.server 4173
```

`npm run build` 会生成 Cloudflare Workers 兼容的 `dist/`。若本地存在 `downloads/`，构建脚本会一并复制安装包；开源仓库默认不提交二进制分发文件。
