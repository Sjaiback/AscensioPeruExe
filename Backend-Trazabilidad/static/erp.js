(() => {
  const dialog = document.getElementById('erp-search-dialog');
  const search = document.getElementById('erp-section-search');
  const openButton = document.getElementById('erp-search-open');
  const closeButton = document.getElementById('erp-search-close');
  const normalize = value => value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase();
  const openSearch = () => { if (!dialog || !dialog.showModal) return; dialog.showModal(); search.value = ''; filterSections(); search.focus(); };
  const filterSections = () => {
    const query = normalize(search.value.trim()); let matches = 0;
    dialog.querySelectorAll('[data-section-name]').forEach(link => {
      link.hidden = !normalize(link.dataset.sectionName).includes(query);
      if (!link.hidden) matches++;
    });
    document.getElementById('erp-search-empty').hidden = matches > 0;
  };
  openButton?.addEventListener('click', openSearch);
  closeButton?.addEventListener('click', () => dialog.close());
  dialog?.addEventListener('click', event => { if (event.target === dialog && (event.clientX < dialog.getBoundingClientRect().left || event.clientX > dialog.getBoundingClientRect().right || event.clientY < dialog.getBoundingClientRect().top || event.clientY > dialog.getBoundingClientRect().bottom)) dialog.close(); });
  search?.addEventListener('input', filterSections);
  search?.addEventListener('keydown', event => { if (event.key === 'Enter') { const first = dialog.querySelector('[data-section-name]:not([hidden])'); if (first) { event.preventDefault(); first.click(); } } });
  document.addEventListener('keydown', event => { if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'k') { event.preventDefault(); if (!dialog.open) openSearch(); else dialog.close(); } });
  const names = {PENDIENTE:'Pendiente',SOLICITADA:'Solicitada',COTIZADO:'Por confirmar',CONFIRMADO:'Confirmado',EN_PRODUCCION:'En producción',PREPARACION:'En preparación',DESPACHADO:'Enviado',ENTREGADO:'Entregado',CANCELADO:'Cancelado',CANCELADA:'Cancelada',CERRADO:'Cerrado',CERRADA:'Cerrada',EN_ABASTECIMIENTO:'En recepción',RECIBIDA:'Recibida',CONCILIADA:'Conciliada',CONCILIADO:'Conciliado',EMITIDO:'Emitido',PAGADO:'Pagado',PARCIAL:'Parcial',ACTIVO:'Activo',INACTIVO:'Inactivo',DISPONIBLE:'Disponible',PRODUCTO_TERMINADO:'Prenda terminada',MATERIA_PRIMA:'Materia prima',TRABAJA:'Trabaja',NO_TRABAJA:'No trabaja',OBSERVADO:'Observado',WEB:'Web',CORREO:'Correo',WHATSAPP:'WhatsApp'};
  Object.assign(names, {DESARROLLO:'En desarrollo',DESCONTINUADO:'Descontinuado',RESERVADO:'Reservado',CUARENTENA:'En revisión',BLOQUEADO:'Bloqueado',APROBADO:'Aprobado',RECHAZADO:'Rechazado',SOLICITADO:'Solicitado',EN_EVALUACION:'En evaluación'});
  document.querySelectorAll('.erp-content .badge, .erp-content select option').forEach(node => { const text = node.textContent.trim(); if (names[text]) node.textContent = names[text]; });
  // Associate existing visible labels without changing submitted names or values.
  document.querySelectorAll('.erp-content form label').forEach((label, index) => {
    if (label.htmlFor || label.querySelector('input,select,textarea')) return;
    const control = label.parentElement.querySelector('input:not([type="hidden"]),select,textarea');
    if (!control) return;
    if (!control.id) control.id = 'erp-field-' + index;
    label.htmlFor = control.id;
  });
  document.querySelectorAll('.erp-content form input:not([type="hidden"]),.erp-content form select,.erp-content form textarea').forEach(control => {
    if (!control.labels?.length && !control.getAttribute('aria-label') && control.placeholder) control.setAttribute('aria-label', control.placeholder);
  });
  document.querySelectorAll('.erp-content form').forEach(form => {
    const submit = form.querySelector('button[type="submit"]');
    if (submit?.parentElement.classList.contains('col-12')) submit.parentElement.classList.add('erp-form-actions');
  });
  const materials = [...document.querySelectorAll('[data-material-stock]')];
  let materialPage = 1, materialFilter = 'all';
  const showMaterials = () => {
    const filtered = materials.filter(row => materialFilter !== 'available' || Number(row.dataset.materialStock) > 0);
    const pages = Math.max(1, Math.ceil(filtered.length / 12));
    materialPage = Math.min(materialPage, pages);
    materials.forEach(row => row.hidden = true);
    filtered.slice((materialPage - 1) * 12, materialPage * 12).forEach(row => row.hidden = false);
    const empty = document.getElementById('erp-stock-empty');
    if (empty) empty.hidden = materialFilter !== 'available' || filtered.length > 0;
    const pager = document.getElementById('erp-material-pagination');
    if (pager) {
      pager.hidden = filtered.length === 0;
      document.getElementById('erp-material-page-label').textContent = filtered.length ? 'Mostrando ' + ((materialPage - 1) * 12 + 1) + '–' + Math.min(materialPage * 12, filtered.length) + ' de ' + filtered.length + ' hilos en esta búsqueda' : '';
      document.getElementById('erp-material-prev').disabled = materialPage <= 1;
      document.getElementById('erp-material-next').disabled = materialPage >= pages;
    }
  };
  document.querySelectorAll('[data-stock-filter]').forEach(button => button.addEventListener('click', () => {
    materialFilter = button.dataset.stockFilter; materialPage = 1;
    document.querySelectorAll('[data-stock-filter]').forEach(item => item.setAttribute('aria-pressed', String(item === button)));
    showMaterials();
  }));
  document.getElementById('erp-material-prev')?.addEventListener('click', () => { materialPage--; showMaterials(); });
  document.getElementById('erp-material-next')?.addEventListener('click', () => { materialPage++; showMaterials(); });
  if (materials.length) showMaterials();
})();
