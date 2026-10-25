(function (root) {
  'use strict';

  function calculate(recipe, catalog) {
    if (!recipe.length || recipe.length > 35) throw Error('Añade al menos un hilo.');
    let total = 0;
    const seen = new Set(), fibers = new Map();
    for (const row of recipe) {
      const units = Math.round(row.percent * 100), yarn = catalog.find(y => y.code === row.code);
      if (!yarn || seen.has(row.code)) throw Error('Selecciona hilos válidos, sin repetir.');
      if (!Number.isFinite(row.percent) || row.percent <= 0 || row.percent > 100 || Math.abs(row.percent * 100 - units) > 0.00001) throw Error('Usa porcentajes positivos con máximo dos decimales.');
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
    result.sort((a, b) => (b.weight % 10000) - (a.weight % 10000) || a.key.localeCompare(b.key));
    for (let i = 0; i < 10000 - assigned; i++) result[i].units++;
    return result.filter(f => f.units > 0).map(f => ({ name: f.name, percent: f.units / 100 })).sort((a, b) => b.percent - a.percent || a.name.localeCompare(b.name));
  }

  if (typeof module !== 'undefined' && module.exports) module.exports = { calculate };
  root.YarnComposition = { calculate, mount };

  function mount(element, catalog, initial) {
    const form = element.closest('form'), cards = element.querySelector('[data-cards]'), add = element.querySelector('[data-add]'), apply = element.querySelector('[data-apply]'), total = element.querySelector('[data-total]'), result = element.querySelector('[data-result]'), hidden = element.querySelector('[data-recipe]'), message = element.querySelector('[data-message]');
    let applied = '';
    const format = n => n.toLocaleString('es-PE', { maximumFractionDigits: 2 });
    const read = () => [...cards.children].map(card => ({ code: card.querySelector('[data-yarn]').value, percent: Number(card.querySelector('[data-percent]').value), grams: Number(card.querySelector('[data-grams]').value), waste: Number(card.querySelector('[data-waste]').value) }));

    function update() {
      const rows = read(), sum = rows.reduce((n, row) => n + (Number.isFinite(row.percent) ? Math.round(row.percent * 100) : 0), 0) / 100;
      total.textContent = format(sum) + ' % / 100 %'; total.className = 'badge ' + (sum === 100 ? 'text-bg-success' : 'text-bg-secondary');
      applied = ''; hidden.value = ''; result.replaceChildren();
      message.textContent = sum > 100 ? 'Excede el 100 % por ' + format(sum - 100) + ' %.' : 'Falta ' + format(Math.max(0, 100 - sum)) + ' %.';
      try { calculate(rows, catalog); apply.disabled = false; message.textContent = 'Mezcla completa. Puedes aplicarla.'; } catch (_) { apply.disabled = true; }
      const selected = rows.map(r => r.code);
      [...cards.children].forEach(card => { const select = card.querySelector('[data-yarn]'); [...select.options].forEach(option => { option.disabled = option.value !== '' && selected.includes(option.value) && option.value !== select.value; }); });
      add.disabled = cards.children.length >= catalog.length;
    }

    function field(label, key, type, placeholder, suffix) {
      const wrap = document.createElement('label'); wrap.className = 'col-4 small text-muted'; wrap.textContent = label;
      const group = document.createElement('div'); group.className = 'input-group input-group-sm mt-1';
      const input = document.createElement('input'); input.className = 'form-control'; input.type = type; input.min = '0'; input.step = '0.01'; input.placeholder = placeholder; input.dataset[key] = '';
      if (key === 'percent') { input.min = '0.01'; input.max = '100'; }
      group.append(input);
      if (suffix) { const span = document.createElement('span'); span.className = 'input-group-text'; span.textContent = suffix; group.append(span); }
      wrap.append(group); return { wrap, input };
    }

    function addCard(row) {
      const card = document.createElement('div'); card.className = 'border rounded-3 p-2 mb-2 bg-light';
      const top = document.createElement('div'); top.className = 'd-flex gap-2 align-items-center mb-2';
      const select = document.createElement('select'); select.className = 'form-select form-select-sm'; select.dataset.yarn = ''; select.setAttribute('aria-label', 'Seleccionar hilo'); select.add(new Option('Selecciona un hilo…', ''));
      catalog.forEach(y => select.add(new Option(y.provider + ' · ' + y.name + ' · ' + y.measure, y.code))); select.value = row.code || '';
      const remove = document.createElement('button'); remove.type = 'button'; remove.className = 'btn btn-sm btn-outline-danger'; remove.textContent = 'Quitar'; top.append(select, remove);
      const detail = document.createElement('div'); detail.className = 'small text-muted mb-2';
      const grid = document.createElement('div'); grid.className = 'row g-2';
      const percent = field('% de mezcla', 'percent', 'number', '0', '%'), grams = field('Gramos por prenda', 'grams', 'number', '0', 'g'), waste = field('Merma', 'waste', 'number', '0', 'g');
      percent.input.value = row.percent || ''; grams.input.value = row.grams || ''; waste.input.value = row.waste || '';
      grid.append(percent.wrap, grams.wrap, waste.wrap); card.append(top, detail, grid); cards.append(card);
      function showDetail() { const yarn = catalog.find(y => y.code === select.value); detail.textContent = yarn ? yarn.fibers.map(f => format(f.percent) + ' % ' + f.name).join(' · ') : 'La composición del hilo se toma del catálogo.'; percent.input.disabled = !yarn; grams.input.disabled = !yarn; waste.input.disabled = !yarn; }
      select.addEventListener('change', () => { showDetail(); update(); }); [percent.input, grams.input, waste.input].forEach(input => input.addEventListener('input', update)); remove.addEventListener('click', () => { card.remove(); update(); }); showDetail(); update();
    }

    function applyRecipe() {
      try {
        const rows = read(); if (rows.some(row => !row.code || !Number.isFinite(row.grams) || row.grams <= 0 || !Number.isFinite(row.waste) || row.waste < 0)) throw Error('Completa gramos y merma (0 si no aplica).');
        const final = calculate(rows, catalog); result.replaceChildren();
        final.forEach(f => { const line = document.createElement('div'); line.className = 'd-flex justify-content-between gap-2 py-1'; line.innerHTML = '<span></span><strong></strong>'; line.children[0].textContent = f.name; line.children[1].textContent = format(f.percent) + ' %'; result.append(line); });
        applied = JSON.stringify(rows); hidden.value = applied; message.textContent = 'Composición aplicada.';
      } catch (error) { message.textContent = error.message; }
    }

    add.addEventListener('click', () => addCard({})); apply.addEventListener('click', applyRecipe);
    form.addEventListener('submit', event => { if (!applied || applied !== JSON.stringify(read())) { event.preventDefault(); message.textContent = 'Completa el 100 % y aplica la composición antes de guardar.'; element.scrollIntoView({ behavior: 'smooth', block: 'center' }); apply.focus(); } });
    if (initial.length) { initial.forEach(addCard); try { calculate(read(), catalog); applyRecipe(); } catch (_) { update(); } } else addCard({});
    if (!catalog.length) { add.disabled = true; message.textContent = 'No hay hilos cargados en el catálogo.'; }
  }
})(typeof window === 'undefined' ? globalThis : window);
