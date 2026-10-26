const assert = require('node:assert/strict');
const {calculate,fromGrams} = require('../static/composition-editor.js');
const catalog = [
  {code:'A',fibers:[{name:'Baby Alpaca',percent:30},{name:'Superfine Alpaca',percent:70}]},
  {code:'B',fibers:[{name:'Baby Alpaca',percent:20},{name:'Superfine Alpaca',percent:80}]}
];
assert.deepEqual(calculate([{code:'A',percent:50},{code:'B',percent:50}],catalog),[
  {name:'Superfine Alpaca',percent:75},{name:'Baby Alpaca',percent:25}
]);
for(const recipe of [[],[{code:'A',percent:99}],[{code:'A',percent:100},{code:'B',percent:1}],
  [{code:'A',percent:50},{code:'A',percent:50}],[{code:'unknown',percent:100}],
  [{code:'A',percent:NaN}],[{code:'A',percent:Infinity}],
  [{code:'A',percent:33.333},{code:'B',percent:66.667}]
]) assert.throws(()=>calculate(recipe,catalog));
const rounded=calculate([{code:'A',percent:33.33},{code:'B',percent:66.67}],[
  {code:'A',fibers:[{name:'Baby Alpaca',percent:50},{name:'Wool',percent:50}]},
  {code:'B',fibers:[{name:'baby   alpaca',percent:50},{name:'Silk',percent:50}]}
]);
assert.equal(rounded.length,3);assert.equal(rounded[0].percent,50);
assert.equal(rounded.reduce((n,f)=>n+Math.round(f.percent*100),0),10000);
const input=require('../data/yarn-catalog-20261007.json');
const real=input.flatMap((y,i)=>y.measures.map((m,j)=>({code:`HIL-${y.supplier}-${String(i+1).padStart(2,'0')}-${String(j+1).padStart(2,'0')}`,fibers:y.fibers})));
for(const yarn of real) assert.equal(calculate([{code:yarn.code,percent:100}],real).reduce((n,f)=>n+Math.round(f.percent*100),0),10000);
assert.deepEqual(calculate([{code:'HIL-INCA-01-01',percent:50},{code:'HIL-MICHELL-19-01',percent:50}],real),[
  {name:'Baby Alpaca',percent:82.5},{name:'Merino Wool',percent:12.5},{name:'Polyamide',percent:5}
]);
console.log('OK: ponderación, redondeo, validaciones y las 35 variantes del catálogo.');
const grams=fromGrams([{code:'A',grams:150,percent:1},{code:'B',grams:50,percent:99}]);
assert.deepEqual(grams,[{code:'A',grams:150,percent:75},{code:'B',grams:50,percent:25}]);
assert.deepEqual(calculate(grams,catalog),[{name:'Superfine Alpaca',percent:72.5},{name:'Baby Alpaca',percent:27.5}]);
assert.equal(fromGrams([{code:'A',grams:1},{code:'B',grams:1},{code:'C',grams:1}]).reduce((n,row)=>n+Math.round(row.percent*100),0),10000);
for(const grams of [0,-1,NaN,Infinity,.000000001,1.0001,100001])assert.throws(()=>fromGrams([{code:'A',grams}]));
assert.throws(()=>fromGrams([{code:'A',grams:1},{code:'A',grams:2}]));
console.log('OK: porcentajes automáticos por gramaje, sin confiar en porcentajes manuales.');
