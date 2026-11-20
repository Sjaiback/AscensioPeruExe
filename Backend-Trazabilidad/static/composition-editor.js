(function (root) {
  'use strict';

  function fromGrams(recipe) {
    if (!recipe.length || recipe.length > 35) throw Error('Añade al menos un hilo e indica sus gramos.');
    const seen = new Set(); let total = 0;
    const rows = recipe.map(row => {
      if (!row.code || seen.has(row.code)) throw Error('Selecciona hilos válidos, sin repetir.');
      seen.add(row.code);
      const grams = Number(row.grams), units = Math.round(grams * 1000);
      if (!Number.isFinite(grams) || grams < 0.001 || grams > 100000 || Math.abs(grams * 1000 - units) > 0.00001) throw Error('Cada hilo necesita gramos positivos, hasta 100000 g y con máximo tres decimales.');
      total += units;
      return {code: row.code, grams, units};
    });
    let assigned = 0;
    rows.forEach((row, index) => { row.index = index; row.percentUnits = Math.floor(row.units * 10000 / total); row.remainder = (row.units * 10000) % total; assigned += row.percentUnits; });
    const order = [...rows].sort((a,b) => b.remainder - a.remainder || a.index - b.index);
    for (let i = 0; i < 10000 - assigned; i++) order[i].percentUnits++;
    return rows.map(row => ({code: row.code, grams: row.grams, percent: row.percentUnits / 100}));
  }

  function calculate(recipe, catalog) {
    if (!recipe.length || recipe.length > 35) throw Error('Añade al menos un hilo.');
    const gramBased = recipe.every(row => row.grams > 0);
    if (gramBased) recipe = fromGrams(recipe);
    let total = 0;
    const seen = new Set(), fibers = new Map();
    for (const row of recipe) {
      const units = gramBased ? Math.round(row.grams * 1000) : Math.round(row.percent * 100), yarn = catalog.find(y => y.code === row.code);
      if (!yarn || seen.has(row.code)) throw Error('Selecciona hilos válidos, sin repetir.');
      if (!gramBased && (!Number.isFinite(row.percent) || row.percent <= 0 || row.percent > 100 || Math.abs(row.percent * 100 - units) > 0.00001)) throw Error('Usa porcentajes positivos con máximo dos decimales.');
      seen.add(row.code); total += units;
      let fiberTotal = 0;
      for (const fiber of yarn.fibers) {
        const name = fiber.name.trim().replace(/\s+/g, ' '), key = name.toLowerCase(), fu = Math.round(fiber.percent * 100);
        if (!name || !Number.isFinite(fiber.percent) || fiber.percent <= 0 || fiber.percent > 100 || Math.abs(fiber.percent * 100 - fu) > 0.00001) throw Error('Composición de hilo inválida.');
        fiberTotal += fu;
        const entry = fibers.get(key) || {name, weight: 0, key};
        entry.weight += units * fu; fibers.set(key, entry);
      }
      if (fiberTotal !== 10000) throw Error('Las fibras de cada hilo deben sumar 100 %.');
    }
    if (!gramBased && total !== 10000) throw Error('Los hilos deben sumar exactamente 100 %.');
    const result = [...fibers.values()]; let assigned = 0;
    result.forEach(f => { f.units = Math.floor(f.weight / total); assigned += f.units; });
    result.sort((a,b) => (b.weight % total) - (a.weight % total) || (a.key < b.key ? -1 : a.key > b.key ? 1 : 0));
    for (let i = 0; i < 10000 - assigned; i++) result[i].units++;
    return result.filter(f => f.units > 0).map(f => ({name: f.name, percent: f.units / 100})).sort((a,b) => b.percent - a.percent || a.name.localeCompare(b.name));
  }

  if (typeof module !== 'undefined' && module.exports) module.exports = {calculate, fromGrams};
  root.YarnComposition = {calculate, fromGrams, mount};

  function mount(element, catalog, initial) {
    const form = element.closest('form'), cards = element.querySelector('[data-cards]'), add = element.querySelector('[data-add]'), total = element.querySelector('[data-total]'), result = element.querySelector('[data-result]'), hidden = element.querySelector('[data-recipe]'), message = element.querySelector('[data-message]'), cost = element.querySelector('[data-cost]');
    const format = n => n.toLocaleString('es-PE', {maximumFractionDigits: 3});
    const read = () => [...cards.children].map(card => ({code: card.querySelector('[data-yarn]').value, grams: Number(card.querySelector('[data-grams]').value)}));
    let fieldIndex = 0;

    function update() {
      const rows = read(); hidden.value = ''; result.replaceChildren();
      cards.querySelectorAll('[data-share]').forEach(output => output.textContent = '—');
      const sum = rows.reduce((n,row) => n + (Number.isFinite(row.grams) && row.grams > 0 ? Math.round(row.grams * 1000) : 0), 0) / 1000;
      total.textContent = format(sum) + ' g';
      total.className = 'badge text-bg-secondary';
      if (cost) {
        const selected = rows.filter(row => row.code && row.grams > 0);
        const missingPrice = selected.some(row => !(catalog.find(y => y.code === row.code)?.pricePerKg > 0));
        const totalCost = selected.reduce((amount, row) => amount + row.grams * ((catalog.find(y => y.code === row.code)?.pricePerKg || 0) / 1000), 0);
        const totalCostMax = selected.reduce((amount, row) => amount + row.grams * ((catalog.find(y => y.code === row.code)?.priceMaxPerKg || catalog.find(y => y.code === row.code)?.pricePerKg || 0) / 1000), 0);
        if (!selected.length) cost.textContent = 'Costo de hilos: completa la receta.';
        else if (missingPrice) cost.textContent = 'Costo de hilos: pendiente. Registra el precio de compra por kg para cada hilo.';
        else cost.textContent = 'Costo estimado de hilos por prenda: USD ' + totalCost.toLocaleString('es-PE', {minimumFractionDigits: 2, maximumFractionDigits: 4}) + (totalCostMax > totalCost ? '–' + totalCostMax.toLocaleString('es-PE', {minimumFractionDigits: 2, maximumFractionDigits: 4}) : '') + ' (precio/kg ÷ 1,000 × gramos).';
      }
      try {
        const shares = fromGrams(rows), final = calculate(shares, catalog);
        shares.forEach((row,i) => cards.children[i].querySelector('[data-share]').textContent = format(row.percent) + ' %');
        final.forEach(fiber => {
          const line = document.createElement('div'); line.className = 'd-flex justify-content-between gap-2 py-1';
          const name = document.createElement('span'), percent = document.createElement('strong');
          name.textContent = fiber.name; percent.textContent = format(fiber.percent) + ' %';
          line.append(name,percent); result.append(line);
        });
        hidden.value = JSON.stringify(shares);
        message.textContent = 'Porcentajes calculados a partir de los gramos.';
        total.className = 'badge text-bg-success';
      } catch (error) {
        message.textContent = !catalog.length ? 'No hay hilos cargados en el catálogo.' : error.message;
      }
      const selected = rows.map(row => row.code);
      [...cards.children].forEach(card => {
        const select = card.querySelector('[data-yarn]');
        [...select.options].forEach(option => { option.disabled = option.value !== '' && selected.includes(option.value) && option.value !== select.value; });
      });
      add.disabled = cards.children.length >= Math.min(catalog.length, 35);
      return Boolean(hidden.value);
    }

    function addCard(row) {
      const index = fieldIndex++;
      const card = document.createElement('div'); card.className = 'border rounded-3 p-3 mb-3 bg-light';
      const top = document.createElement('div'); top.className = 'd-flex justify-content-between align-items-center mb-2';
      const title = document.createElement('label'); title.className = 'form-label mb-0'; title.htmlFor = 'recipe-yarn-' + index; title.textContent = 'Tipo de hilo';
      const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'btn btn-sm btn-outline-secondary'; remove.textContent = 'Quitar';
      top.append(title,remove);
      const select = document.createElement('select'); select.className = 'form-select form-select-sm mb-2'; select.dataset.yarn = ''; select.id = title.htmlFor; select.required = true;
      select.add(new Option('Selecciona un hilo…', ''));
      catalog.forEach(yarn => select.add(new Option(yarn.provider + ' · ' + yarn.name + ' · ' + yarn.measure, yarn.code)));
      select.value = row.code || '';
      const detail = document.createElement('div'); detail.className = 'small text-muted mb-3';
      const label = document.createElement('label'); label.className = 'form-label'; label.textContent = 'Gramos por prenda'; label.htmlFor = 'recipe-grams-' + index;
      const group = document.createElement('div'); group.className = 'input-group input-group-sm';
      const grams = document.createElement('input'); grams.className = 'form-control'; grams.type = 'number'; grams.min = '0.001'; grams.max = '100000'; grams.step = '0.001'; grams.placeholder = 'Ejemplo: 150'; grams.dataset.grams = ''; grams.required = true; grams.id = label.htmlFor; grams.value = row.grams > 0 ? row.grams : '';
      const suffix = document.createElement('span'); suffix.className = 'input-group-text'; suffix.textContent = 'g'; group.append(grams,suffix);
      const shareLine = document.createElement('div'); shareLine.className = 'd-flex justify-content-between small text-muted mt-2';
      const shareLabel = document.createElement('span'); shareLabel.textContent = 'Porcentaje calculado';
      const share = document.createElement('output'); share.dataset.share = ''; share.setAttribute('aria-label','Porcentaje calculado del hilo'); share.textContent = '—'; shareLine.append(shareLabel,share);
      card.append(top,select,detail,label,group,shareLine); cards.append(card);
      function showDetail() { const yarn = catalog.find(y => y.code === select.value); const price = yarn?.pricePerKg > 0 ? ' · USD ' + format(yarn.pricePerKg) + (yarn.priceMaxPerKg > yarn.pricePerKg ? '–' + format(yarn.priceMaxPerKg) : '') + '/kg' : ' · precio pendiente'; detail.textContent = yarn ? yarn.fibers.map(f => format(f.percent) + ' % ' + f.name).join(' · ') + price : 'La composición y el precio del hilo se toman del catálogo.'; grams.disabled = !yarn; }
      select.addEventListener('change', () => { showDetail(); update(); });
      grams.addEventListener('input', update);
      remove.addEventListener('click', () => { card.remove(); update(); });
      showDetail(); update();
    }

    add.addEventListener('click', () => addCard({}));
    form.addEventListener('submit', event => {
      if (!update()) { event.preventDefault(); element.scrollIntoView({behavior:'auto',block:'center'}); cards.querySelector('[data-grams]:enabled, [data-yarn]')?.focus(); }
    });
    if (initial.length) initial.forEach(addCard); else addCard({});
    update();
  }
})(typeof window === 'undefined' ? globalThis : window);
