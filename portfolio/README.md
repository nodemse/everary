# nodemse.github.io

Portfolio de Noam (nodemse) : https://nodemse.github.io/

Un mobile suspendu en 3D (Three.js) : chaque lettre de « no·de·m·s·e » est un objet.
Le bundle `assets/main.js` est généré depuis `src/main.js` :

```
npm i three esbuild
npx esbuild src/main.js --bundle --minify --format=iife --outfile=assets/main.js
```
