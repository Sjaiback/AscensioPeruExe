-- Seed Ascencio — productos y roles (port del seed MySQL)

INSERT INTO products (slug,name,category,price,image,fiber,summary,featured,active,countries,export_enabled) VALUES
('ruana-mimi','Ruana Mimi','Ruanas',289.00,'assets/img/source-05.webp','Baby alpaca','Ruana envolvente de caída elegante, suave y cálida.',TRUE,TRUE,'PE,US,ES,CL',TRUE),
('poncho-gabi','Poncho Gabi','Ponchos',329.00,'assets/img/source-06.webp','Alpaca y lana','Poncho amplio de lectura contemporánea y memoria andina.',TRUE,TRUE,'PE,US,ES,CL',TRUE),
('ruana-camila','Ruana Camila','Ruanas',349.00,'assets/img/source-07.webp','Fibra natural','Textura premium con cuadros suaves para uso diario.',TRUE,TRUE,'PE,CL',TRUE),
('panuelo-cory','Pañuelo Cory','Pañuelos',149.00,'assets/img/source-01.webp','Baby alpaca','Pañuelo ligero para regalar o acompañar viajes.',TRUE,TRUE,'PE,US,ES,CL',TRUE),
('cojin-amaro','Cojín Amaro','Casa',119.00,'assets/img/source-08.webp','Fibra natural','Acento textil para espacios con carácter artesanal.',FALSE,FALSE,'PE',FALSE),
('chalina-filomena','Chalina Filomena','Chalinas',179.00,'assets/img/source-02.webp','Alpaca','Abrigo fino, compacto y fácil de combinar.',FALSE,TRUE,'PE,US,ES',TRUE)
ON CONFLICT (slug) DO UPDATE SET
  name=EXCLUDED.name, category=EXCLUDED.category, price=EXCLUDED.price, image=EXCLUDED.image,
  fiber=EXCLUDED.fiber, summary=EXCLUDED.summary, featured=EXCLUDED.featured,
  active=EXCLUDED.active, countries=EXCLUDED.countries, export_enabled=EXCLUDED.export_enabled;

INSERT INTO roles (slug,name,description,permissions) VALUES
('super_admin','Super Admin','Control total: usuarios, catálogo, ventas, CRM, reclamos, tráfico y configuración.','dashboard,orders,products,exports,leads,customers,claims,traffic,users,roles,audit,settings'),
('ventas','Ventas','Gestiona catálogo, pedidos, clientes y seguimiento comercial.','dashboard,orders,products,exports,leads,customers'),
('despacho','Despacho','Gestiona pedidos listos, agencia de envío y trazabilidad.','dashboard,orders'),
('soporte','Soporte','Atiende reclamos, quejas y comunicaciones postventa.','dashboard,customers,claims'),
('marketing','Marketing','Consulta oportunidades, clientes y tráfico para campañas y SEO.','dashboard,leads,customers,traffic')
ON CONFLICT (slug) DO UPDATE SET
  name=EXCLUDED.name, description=EXCLUDED.description, permissions=EXCLUDED.permissions;