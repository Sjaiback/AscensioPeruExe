import Image from 'next/image';
import {ArrowRight, HandHeart, Leaf, MapPinned, ShieldCheck} from 'lucide-react';
import {Link} from '@/i18n/navigation';
import {getProducts} from '@/lib/backend';
import {NewsletterInvite} from './newsletter-invite';
import {HeroCarousel} from './hero-carousel';

type Locale='es'|'en'|'it'|'fr'|'pl';
const copy={
  es:{notice:'Envío gratuito en Perú desde S/ 350',subtitle:'Lujo sostenible de los Andes',cta:'Descubre la colección',featured:'Selección de la casa',categories:'Categorías destacadas',commitment:'Nuestro compromiso',origin:'Orígenes sostenibles',originBody:'Fibras elegidas con respeto por su entorno.',fair:'Comercio justo',fairBody:'Relaciones duraderas con nuestros artesanos.',local:'Artesanía local',localBody:'Cada pieza nace y se termina en Huancayo.',trace:'Origen verificable',traceBody:'Trazabilidad preparada para cada prenda.',sweaters:'Sweaters',ruanas:'Ruanas',accessories:'Accesorios',private:'Edición privada'},
  en:{notice:'Complimentary Peru delivery from S/ 350',subtitle:'Sustainable luxury from the Andes',cta:'Discover the collection',featured:'House selection',categories:'Featured categories',commitment:'Our commitment',origin:'Sustainable origins',originBody:'Fibres selected with respect for their environment.',fair:'Fair trade',fairBody:'Lasting relationships with our artisans.',local:'Local craftsmanship',localBody:'Every piece is born and finished in Huancayo.',trace:'Verifiable origin',traceBody:'Traceability prepared for every garment.',sweaters:'Sweaters',ruanas:'Ruanas',accessories:'Accessories',private:'Private edition'},
  it:{notice:'Consegna gratuita in Perù da S/ 350',subtitle:'Lusso sostenibile delle Ande',cta:'Scopri la collezione',featured:'Selezione della casa',categories:'Categorie in evidenza',commitment:'Il nostro impegno',origin:'Origini sostenibili',originBody:'Fibre scelte nel rispetto del loro ambiente.',fair:'Commercio equo',fairBody:'Rapporti duraturi con i nostri artigiani.',local:'Artigianato locale',localBody:'Ogni capo nasce e si rifinisce a Huancayo.',trace:'Origine verificabile',traceBody:'Tracciabilità per ogni capo.',sweaters:'Maglieria',ruanas:'Ruane',accessories:'Accessori',private:'Edizione privata'},
  fr:{notice:'Livraison offerte au Pérou dès S/ 350',subtitle:'Le luxe durable des Andes',cta:'Découvrir la collection',featured:'Sélection de la maison',categories:'Catégories en vedette',commitment:'Notre engagement',origin:'Origines durables',originBody:'Des fibres choisies dans le respect de leur environnement.',fair:'Commerce équitable',fairBody:'Des relations durables avec nos artisans.',local:'Artisanat local',localBody:'Chaque pièce naît et se termine à Huancayo.',trace:'Origine vérifiable',traceBody:'Une traçabilité préparée pour chaque pièce.',sweaters:'Maille',ruanas:'Ruanas',accessories:'Accessoires',private:'Édition privée'},
  pl:{notice:'Bezpłatna dostawa w Peru od S/ 350',subtitle:'Zrównoważony luksus z Andów',cta:'Odkryj kolekcję',featured:'Wybór domu',categories:'Polecane kategorie',commitment:'Nasze zobowiązanie',origin:'Zrównoważone pochodzenie',originBody:'Włókna wybierane z szacunkiem dla środowiska.',fair:'Sprawiedliwy handel',fairBody:'Trwałe relacje z naszymi rzemieślnikami.',local:'Lokalne rzemiosło',localBody:'Każda rzecz powstaje i jest wykańczana w Huancayo.',trace:'Weryfikowalne pochodzenie',traceBody:'Identyfikowalność przygotowana dla każdej rzeczy.',sweaters:'Swetry',ruanas:'Ruany',accessories:'Akcesoria',private:'Edycja prywatna'}
} as const;

export async function RetailHome({locale}:{locale:string}){
  const t=copy[(locale in copy?locale:'en') as Locale];
  const products=await getProducts(locale);
  const featured=['ruana-mimi','poncho-gabi','ruana-camila'].map(slug=>products.find(product=>product.slug===slug)).filter((product):product is NonNullable<typeof product>=>Boolean(product?.public));
  const categories=[{name:t.sweaters,image:'/media/source-06.webp'},{name:t.ruanas,image:'/media/source-05.webp'},{name:t.accessories,image:'/media/source-01.webp'},{name:t.private,image:'/media/source-07.webp'}];
  const commitments=[{icon:Leaf,title:t.origin,body:t.originBody},{icon:HandHeart,title:t.fair,body:t.fairBody},{icon:MapPinned,title:t.local,body:t.localBody},{icon:ShieldCheck,title:t.trace,body:t.traceBody}];
  return <main className="retail-home">
    <section className="retail-hero">
      <HeroCarousel locale={locale}/>
    </section>
    <section className="retail-featured"><p className="retail-section-label">{t.featured}</p><div>{featured.map((product,index)=><Link href={`/catalogo/${product.slug}`} className="retail-feature-card" key={product.slug}><figure><Image src={product.image} fill sizes="(max-width:720px) 82vw, 33vw" alt={product.name}/>{index===0&&<span>Nuevo</span>}{index===2&&<span>Premium</span>}</figure><h2>{product.name}</h2><p>{product.fiber}</p></Link>)}</div></section>
    <section className="retail-categories"><header><h2>{t.categories}</h2><Link href="/catalogo" aria-label={t.cta}><ArrowRight/></Link></header><div>{categories.map(category=><Link href="/catalogo" key={category.name}><figure><Image src={category.image} fill sizes="(max-width:720px) 47vw, 25vw" alt=""/></figure><p>{category.name}</p></Link>)}</div></section>
    <section className="retail-commitment"><h2>{t.commitment}</h2><div className="commitment-grid">{commitments.map(({icon:Icon,title,body})=><article key={title}><Icon size={36} strokeWidth={1.15}/><h3>{title}</h3><p>{body}</p></article>)}</div><div className="commitment-origin"><span>PE</span><p>Huancayo<br/>3,259 m</p></div></section>
    <NewsletterInvite/>
  </main>;
}
