package i18n

import "strings"

var copy = map[string]map[string]string{
	"es": {
		"skip": "Ir al contenido", "home": "Inicio", "catalog": "Catálogo", "atelier": "Atelier",
		"manufacturing": "Confecciones", "quotes": "Cotizaciones", "order": "Mi pedido", "claims": "Reclamaciones",
		"bag": "Bolsa", "menu": "Menú", "account": "Mi cuenta", "access": "Acceso clientes", "logout": "Salir",
		"export_quote": "Solicitar cotización", "nav_note": "Textiles premium · Hecho en Huancayo",
		"public_collection": "Colección Ascencio", "catalog_title": "Piezas para vestir y habitar.",
		"catalog_intro":       "Textiles seleccionados por tacto, caída y presencia.",
		"international_intro": "Catálogo internacional de referencia. Cada exportación se cotiza según volumen, destino, transporte e Incoterm® acordado.",
		"all":                 "Todo", "search": "Buscar", "search_placeholder": "Nombre, fibra o categoría",
		"view_piece": "Ver pieza", "add_cart": "Añadir al carrito", "added": "Añadido", "sold_out": "Agotado",
		"login_to_view":   "Inicia sesión para ver la colección reservada",
		"no_results":      "No encontramos una pieza con esos criterios.",
		"export_only":     "Las compras internacionales se atienden mediante cotización; no se procesa pago en línea.",
		"back_collection": "Volver a la colección", "made_in_peru": "Hecho en Perú", "quantity": "Cantidad",
		"care": "Cuidado de la pieza", "delivery": "Entrega y cambios", "national_shipping": "Pago coordinado y despacho nacional.",
		"technical_sheet": "Ficha técnica", "composition": "Composición", "colors": "Colores", "sizes": "Tallas",
		"dimensions": "Dimensiones", "weight": "Peso", "origin": "Origen", "hs_code": "Partida referencial",
		"minimum": "Pedido mínimo", "lead_time": "Plazo de producción", "days": "días", "units": "unidades",
		"export_notice": "Producto disponible para evaluación de exportación. La cotización final define precio, moneda, Incoterm® y lugar de entrega.",
		"language":      "Idioma",
	},
	"en": {
		"skip": "Skip to content", "home": "Home", "catalog": "Catalog", "atelier": "Atelier",
		"manufacturing": "Manufacturing", "quotes": "Enquiries", "order": "My order", "claims": "Claims",
		"bag": "Bag", "menu": "Menu", "account": "My account", "access": "Client access", "logout": "Sign out",
		"export_quote": "Request a quote", "nav_note": "Premium textiles · Made in Huancayo",
		"public_collection": "Ascencio collection", "catalog_title": "Textiles to wear and inhabit.",
		"catalog_intro":       "Pieces selected for texture, drape and presence.",
		"international_intro": "International reference catalog. Every export is quoted according to volume, destination, transport and the agreed Incoterm® rule.",
		"all":                 "All", "search": "Search", "search_placeholder": "Name, fiber or category",
		"view_piece": "View piece", "add_cart": "Add to bag", "added": "Added", "sold_out": "Sold out",
		"login_to_view":   "Sign in to view the reserved collection",
		"no_results":      "No pieces match those criteria.",
		"export_only":     "International purchases are handled by quotation; online payment is not available.",
		"back_collection": "Back to collection", "made_in_peru": "Made in Peru", "quantity": "Quantity",
		"care": "Product care", "delivery": "Delivery and returns", "national_shipping": "Coordinated payment and domestic delivery.",
		"technical_sheet": "Technical sheet", "composition": "Composition", "colors": "Colors", "sizes": "Sizes",
		"dimensions": "Dimensions", "weight": "Weight", "origin": "Origin", "hs_code": "Reference HS code",
		"minimum": "Minimum order", "lead_time": "Production lead time", "days": "days", "units": "units",
		"export_notice": "Available for export assessment. The final quotation defines price, currency, Incoterm® rule and named place.",
		"language":      "Language",
	},
	"fr": {
		"skip": "Aller au contenu", "home": "Accueil", "catalog": "Catalogue", "atelier": "Atelier",
		"manufacturing": "Confection", "quotes": "Demandes", "order": "Ma commande", "claims": "Réclamations",
		"bag": "Panier", "menu": "Menu", "account": "Mon compte", "access": "Accès clients", "logout": "Déconnexion",
		"export_quote": "Demander un devis", "nav_note": "Textiles premium · Fabriqués à Huancayo",
		"public_collection": "Collection Ascencio", "catalog_title": "Des textiles à porter et à habiter.",
		"catalog_intro":       "Pièces sélectionnées pour leur toucher, leur tombé et leur présence.",
		"international_intro": "Catalogue international de référence. Chaque exportation est cotée selon le volume, la destination, le transport et la règle Incoterm® convenue.",
		"all":                 "Tout", "search": "Rechercher", "search_placeholder": "Nom, fibre ou catégorie",
		"view_piece": "Voir la pièce", "add_cart": "Ajouter", "added": "Ajouté", "sold_out": "Épuisé",
		"login_to_view":   "Connectez-vous pour voir la collection réservée",
		"no_results":      "Aucune pièce ne correspond à ces critères.",
		"export_only":     "Les achats internationaux sont traités sur devis; aucun paiement en ligne.",
		"back_collection": "Retour à la collection", "made_in_peru": "Fabriqué au Pérou", "quantity": "Quantité",
		"care": "Entretien", "delivery": "Livraison et retours", "national_shipping": "Paiement coordonné et livraison nationale.",
		"technical_sheet": "Fiche technique", "composition": "Composition", "colors": "Couleurs", "sizes": "Tailles",
		"dimensions": "Dimensions", "weight": "Poids", "origin": "Origine", "hs_code": "Code SH indicatif",
		"minimum": "Commande minimale", "lead_time": "Délai de production", "days": "jours", "units": "unités",
		"export_notice": "Disponible pour étude export. Le devis final définit prix, devise, règle Incoterm® et lieu convenu.",
		"language":      "Langue",
	},
	"pt": {
		"skip": "Ir para o conteúdo", "home": "Início", "catalog": "Catálogo", "atelier": "Ateliê",
		"manufacturing": "Confecção", "quotes": "Cotações", "order": "Meu pedido", "claims": "Reclamações",
		"bag": "Sacola", "menu": "Menu", "account": "Minha conta", "access": "Acesso de clientes", "logout": "Sair",
		"export_quote": "Solicitar cotação", "nav_note": "Têxteis premium · Feitos em Huancayo",
		"public_collection": "Coleção Ascencio", "catalog_title": "Têxteis para vestir e habitar.",
		"catalog_intro":       "Peças selecionadas por toque, caimento e presença.",
		"international_intro": "Catálogo internacional de referência. Cada exportação é cotada conforme volume, destino, transporte e regra Incoterm® acordada.",
		"all":                 "Tudo", "search": "Buscar", "search_placeholder": "Nome, fibra ou categoria",
		"view_piece": "Ver peça", "add_cart": "Adicionar", "added": "Adicionado", "sold_out": "Esgotado",
		"login_to_view":   "Entre para ver a coleção reservada",
		"no_results":      "Nenhuma peça corresponde aos critérios.",
		"export_only":     "Compras internacionais são atendidas por cotação; não há pagamento online.",
		"back_collection": "Voltar à coleção", "made_in_peru": "Feito no Peru", "quantity": "Quantidade",
		"care": "Cuidados", "delivery": "Entrega e trocas", "national_shipping": "Pagamento coordenado e entrega nacional.",
		"technical_sheet": "Ficha técnica", "composition": "Composição", "colors": "Cores", "sizes": "Tamanhos",
		"dimensions": "Dimensões", "weight": "Peso", "origin": "Origem", "hs_code": "Código SH referencial",
		"minimum": "Pedido mínimo", "lead_time": "Prazo de produção", "days": "dias", "units": "unidades",
		"export_notice": "Disponível para avaliação de exportação. A cotação final define preço, moeda, Incoterm® e local nomeado.",
		"language":      "Idioma",
	},
	"de": {
		"skip": "Zum Inhalt", "home": "Start", "catalog": "Katalog", "atelier": "Atelier",
		"manufacturing": "Fertigung", "quotes": "Anfragen", "order": "Meine Bestellung", "claims": "Reklamationen",
		"bag": "Warenkorb", "menu": "Menü", "account": "Mein Konto", "access": "Kundenzugang", "logout": "Abmelden",
		"export_quote": "Angebot anfragen", "nav_note": "Premium-Textilien · Hergestellt in Huancayo",
		"public_collection": "Ascencio Kollektion", "catalog_title": "Textilien zum Tragen und Wohnen.",
		"catalog_intro":       "Ausgewählt nach Haptik, Fall und Ausdruck.",
		"international_intro": "Internationaler Referenzkatalog. Jeder Export wird nach Menge, Ziel, Transport und vereinbarter Incoterm®-Regel kalkuliert.",
		"all":                 "Alle", "search": "Suchen", "search_placeholder": "Name, Faser oder Kategorie",
		"view_piece": "Produkt ansehen", "add_cart": "Hinzufügen", "added": "Hinzugefügt", "sold_out": "Ausverkauft",
		"login_to_view":   "Anmelden, um die reservierte Kollektion zu sehen",
		"no_results":      "Keine passenden Produkte gefunden.",
		"export_only":     "Internationale Käufe erfolgen per Angebot; keine Online-Zahlung.",
		"back_collection": "Zurück zur Kollektion", "made_in_peru": "Hergestellt in Peru", "quantity": "Menge",
		"care": "Pflege", "delivery": "Lieferung und Rückgabe", "national_shipping": "Koordinierte Zahlung und Inlandslieferung.",
		"technical_sheet": "Technisches Datenblatt", "composition": "Zusammensetzung", "colors": "Farben", "sizes": "Größen",
		"dimensions": "Abmessungen", "weight": "Gewicht", "origin": "Ursprung", "hs_code": "HS-Code (Referenz)",
		"minimum": "Mindestmenge", "lead_time": "Produktionszeit", "days": "Tage", "units": "Einheiten",
		"export_notice": "Für Exportprüfung verfügbar. Das endgültige Angebot legt Preis, Währung, Incoterm®-Regel und benannten Ort fest.",
		"language":      "Sprache",
	},
}

func Tr(locale, key string) string {
	if m, ok := copy[locale]; ok {
		if v, ok := m[key]; ok {
			return v
		}
	}
	if v, ok := copy["en"][key]; ok {
		return v
	}
	return strings.TrimSpace(key)
}

func LocaleName(locale string) string {
	names := map[string]string{"es": "Español", "en": "English", "fr": "Français", "pt": "Português", "de": "Deutsch"}
	if n, ok := names[locale]; ok {
		return n
	}
	return locale
}
