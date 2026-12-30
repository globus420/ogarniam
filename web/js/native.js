/* Połączenie z natywną aplikacją iOS. W przeglądarce i w Claude Native jest puste, a reszta działa jak zawsze. */
'use strict';
const Native=(()=>{const h=window.webkit?.messageHandlers?.og;if(!h||location.protocol!=='ogarniam:')return null;const wait={},send=o=>{try{h.postMessage(JSON.stringify(o))}catch{}};
 const api={low:false,allowed:null,send,ask:(t,ms=8000,o={})=>new Promise(r=>{wait[t]=r;send({...o,t});if(ms)setTimeout(()=>{if(wait[t]===r){delete wait[t];r(null)}},ms)}),level:1,icon:'',mySound:'',hevyApp:false,onWater:null,onQueue:null,onCal:null,onResume:null,onUpdate:null,upd:'',onStatus:null,onSaveFailed:null};
 window.__og={reply(k,v){const r=wait[k];delete wait[k];r?.(v)},water(l){api.onWater?.(l)},queue(l){api.onQueue?.(l)},calChanged(){api.onCal?.()},resumed(){api.onResume?.()},status(a){api.allowed=a;api.onStatus?.(a)},update(s,m){api.upd=s;api.onUpdate?.(s,m)},saveFailed(){api.onSaveFailed?.()}};document.documentElement.classList.add('nat');return api})();
