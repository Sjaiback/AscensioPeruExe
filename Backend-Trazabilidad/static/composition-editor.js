(function (root) {
  'use strict';
  function calculate(recipe, catalog) {
    if (!recipe.length || recipe.length > 35) throw Error('Selecciona al menos un hilo.');
    let total = 0;
    const seen = new Set(), fibers = new Map();
    for (const row of recipe) {
      const units = Math.round(row.percent * 100), yarn = catalog.find(y => y.code === row.code);
      if (!yarn || seen.has(row.code)) throw Error('Selecciona hilos válidos, sin repetir.');
      if (!Number.isFinite(row.percent) || row.percent <= 0 || row.percent > 100 || Math.abs(row.percent * 100 - units) > 0.00001) throw Error('Indica porcentajes positivos con máximo dos decimales.');
      seen.add(row.code); total += units;
      let fiberTotal = 0;
      for (const fiber of yarn.fibers) {
        const name = fiber.name.trim().replace(/\s+/g, ' '), key = name.toLowerCase(), fu = Math.round(fiber.percent * 100);
        if (!name || !Number.isFinite(fiber.percent) || fiber.percent <= 0 || fiber.percent > 100 || Math.abs(fiber.percent * 100 - fu) > 0.00001) throw Error('Composición de hilo inválida.');
        fiberTotal += fu;
        const entry = fibers.get(key) || { name, weight: 0, key };
        entry.weight += units * fu; fibers.set(key, entry);
      }
      if (fiberTotal !== 10000) throw Error('Las fibras de cada hilo deben sumar 100 %.');
    }
    if (total !== 10000) throw Error('Los hilos deben sumar exactamente 100 %.');
    const result = [...fibers.values()]; let assigned = 0;
    result.forEach(f => { f.units = Math.floor(f.weight / 10000); assigned += f.units; });
    result.sort((a,b) => (b.weight % 10000) - (a.weight % 10000) || (a.key < b.key ? -1 : a.key > b.key ? 1 : 0));
    for (let i=0; i < 10000-assigned; i++) result[i].units++;
    return result.filter(f => f.units > 0).map(f => ({ name: f.name, percent: f.units / 100 })).sort((a,b) => b.percent-a.percent || a.name.localeCompare(b.name));
  }
  if (typeof module !== 'undefined' && module.exports) module.exports = { calculate };
  root.YarnComposition = { calculate, mount };
  function mount(element, catalog, initial) {
    const form = element.closest('form'), cards = element.querySelector('[data-cards]'), add = element.querySelector('[data-add]'), apply = element.querySelector('[data-apply]'), total = element.querySelector('[data-total]'), result = element.querySelector('[data-result]'), hidden = element.querySelector('[data-recipe]'), message = element.querySelector('[data-message]');
    let applied = '';
    const format = n => n.toLocaleString('es-PE', { maximumFractionDigits: 2 });
    const read = () => [...cards.children].map(card => ({code: card.querySelector('select').value, percent: Number(card.querySelector('input').value), grams: Number(card.querySelector('[aria-label="Gramos del hilo por prenda"]').value), waste: Number(card.querySelector('[aria-label="Merma del hilo por prenda"]').value)}));
    function update() {
    const rows = read(), sum = rows.reduce((n,row) => n+(Number.isFinite(row.percent) ? Math.round(row.percent*100) : 0),0)/100;
      total.textContent = format(sum)+' % / 100 %'; total.className = 'badge '+(sum===100 ? 'text-bg-success' : 'text-bg-secondary');
      applied = ''; hidden.value = ''; result.replaceChildren();
      message.textContent = sum > 100 ? 'Te excediste por '+format(sum-100)+' %.' : 'Falta '+format(Math.max(0,100-sum))+' % para completar la mezcla.';
      try { calculate(rows,catalog); apply.disabled = false; message.textContent = 'Mezcla completa. Pulsa Aplicar composición.'; } catch (_) { apply.disabled = true; }
      const selected = rows.map(r=>r.code);
      [...cards.children].forEach(card => { const select=card.querySelector('select'); [...select.options].forEach(option => { option.disabled=option.value!=='' && selected.includes(option.value) && option.value!==select.value; }); });
      add.disabled = cards.children.length>=catalog.length;
    }
    function addCard(row) {
      const card=document.createElement('div'); card.className='border rounded-3 p-3 mb-3 bg-light';
      const label=document.createElement('label');label.className='form-label fw-semibold';label.textContent='Hilo';
      const select=document.createElement('select');select.className='form-select';select.setAttribute('aria-label','Seleccionar hilo');
      const placeholder=new Option('Selecciona un hilo…','');select.add(placeholder);
      catalog.forEach(y=>select.add(new Option(y.provider+' · '+y.name+' · '+y.measure,y.code)));
      select.value=row.code || '';
      const blend=document.createElement('p');blend.className='small text-muted my-2';
      const percentageLabel=document.createElement('label');percentageLabel.className='form-label small';percentageLabel.textContent='Aporte a la prenda (% del peso de los hilos)';
      const group=document.createElement('div');group.className='input-group';
      const input=document.createElement('input');input.className='form-control';input.type='number';input.min='0.01';input.max='100';input.step='0.01';input.placeholder='Porcentaje';input.setAttribute('aria-label','Porcentaje del hilo');input.value=row.percent || '';
      const unit=document.createElement('span');unit.className='input-group-text';unit.textContent='%';
      const gramsLabel=document.createElement('label');gramsLabel.className='form-label small mt-2';gramsLabel.textContent='Gramaje de este hilo por prenda';
      const gramsGroup=document.createElement('div');gramsGroup.className='input-group';
      const grams=document.createElement('input');grams.className='form-control';grams.type='number';grams.min='0';grams.step='0.001';grams.placeholder='Ej. 120';grams.setAttribute('aria-label','Gramos del hilo por prenda');grams.value=row.grams || '';
      const gramsUnit=document.createElement('span');gramsUnit.className='input-group-text';gramsUnit.textContent='g';gramsGroup.append(grams,gramsUnit);
      const wasteLabel=document.createElement('label');wasteLabel.className='form-label small mt-2';wasteLabel.textContent='Merma de este hilo por prenda';
      const wasteGroup=document.createElement('div');wasteGroup.className='input-group';
      const waste=document.createElement('input');waste.className='form-control';waste.type='number';waste.min='0';waste.step='0.001';waste.placeholder='Ej. 3';waste.setAttribute('aria-label','Merma del hilo por prenda');waste.value=row.waste || '';
      const wasteUnit=document.createElement('span');wasteUnit.className='input-group-text';wasteUnit.textContent='g';wasteGroup.append(waste,wasteUnit);
      const remove=document.createElement('button');remove.type='button';remove.className='btn btn-outline-danger';remove.textContent='Quitar';
      group.append(input,unit,remove);card.append(label,select,blend,percentageLabel,group,gramsLabel,gramsGroup,wasteLabel,wasteGroup);cards.append(card);
      function showBlend(){ const yarn=catalog.find(y=>y.code===select.value);blend.textContent=yarn ? yarn.fibers.map(f=>format(f.percent)+' % '+f.name).join(' · ') : 'Selecciona primero el hilo; su composición se toma del catálogo.';input.disabled=!yarn;grams.disabled=!yarn;waste.disabled=!yarn; }
      select.addEventListener('change',()=>{showBlend();update();});input.addEventListener('input',update);grams.addEventListener('input',update);waste.addEventListener('input',update);remove.addEventListener('click',()=>{card.remove();update();});showBlend();update();
    }
    function applyRecipe() {
      try {
        const rows=read();
        if (rows.some(row => !row.code || !Number.isFinite(row.grams) || row.grams <= 0 || !Number.isFinite(row.waste) || row.waste < 0)) throw Error('Indica los gramos por prenda y la merma (0 si no aplica) para cada hilo.');
        const final=calculate(rows,catalog);result.replaceChildren();
        final.forEach(f=>{const line=document.createElement('div');line.className='d-flex justify-content-between gap-2 py-1';const name=document.createElement('span');name.textContent=f.name;const percent=document.createElement('strong');percent.textContent=format(f.percent)+' %';line.append(name,percent);result.append(line);});
        applied=JSON.stringify(rows);hidden.value=applied;message.textContent='Composición aplicada. Se guardará junto con la prenda.';
      } catch(error){message.textContent=error.message;}
    }
    add.addEventListener('click',()=>addCard({}));apply.addEventListener('click',applyRecipe);
    form.addEventListener('submit',event=>{if(!applied || applied!==JSON.stringify(read())){event.preventDefault();message.textContent='Completa el 100 % y aplica la composición antes de guardar.';element.scrollIntoView({behavior:'smooth',block:'center'});apply.focus();}});
    if(initial.length){initial.forEach(addCard);try{calculate(read(),catalog);applyRecipe();}catch(_){update();}}else{addCard({});}
    if(!catalog.length){add.disabled=true;message.textContent='No hay hilos cargados en el catálogo.';}
  }
})(typeof window === 'undefined' ? globalThis : window);
