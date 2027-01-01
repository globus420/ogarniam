# Pośrednik AI

Mały serwer w darmowym planie Cloudflare Workers. Trzyma klucz OpenRouter, żeby nie trzeba było wkładać go do aplikacji ani do tego publicznego repozytorium.

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/globus420/ogarniam/tree/main/ai-serwer)

1. Na [openrouter.ai/settings/keys](https://openrouter.ai/settings/keys) zrób osobny klucz i ustaw mu limit, np. 5 dolarów miesięcznie.
2. Kliknij przycisk wyżej i wklej klucz w polu `OPENROUTER_KEY`.
3. Po wdrożeniu dostaniesz adres `https://ogarniam-ai.….workers.dev`. To nie jest tajemnica. Wpisuje się go w `web/js/serwer.js`.

Serwer przepuszcza tylko rozmowę, używa jednego taniego modelu (`MODEL` w `wrangler.jsonc`), liczy wiadomości na osobę i na wszystkich, i nie zapisuje treści.
