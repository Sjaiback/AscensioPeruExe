export type Product = {
  slug: string;
  name: string;
  category: string;
  fiber: string;
  description: string;
  price: number;
  stock?: number;
  image: string;
  gallery: string[];
  colors: {name: string; hex: string}[];
  sizes: string[];
  public: boolean;
  badge?: string;
};

export const products: Product[] = [
  {slug:'ruana-mimi',name:'Ruana Mimi',category:'Ruanas',fiber:'100% Baby Alpaca',description:'Una silueta envolvente de caída serena, terminada a mano en Huancayo.',price:289,image:'/media/source-05.webp',gallery:['/media/source-05.webp','/media/source-03.webp','/media/source-12.webp'],colors:[{name:'Niebla',hex:'#b9b2a7'},{name:'Carbón',hex:'#242522'}],sizes:['Única'],public:true,badge:'Más elegida'},
  {slug:'poncho-gabi',name:'Poncho Gabi',category:'Ponchos',fiber:'Alpaca & lana merino',description:'Volumen contemporáneo con memoria andina y tacto naturalmente cálido.',price:329,image:'/media/source-06.webp',gallery:['/media/source-06.webp','/media/source-05.webp','/media/source-03.webp'],colors:[{name:'Tierra',hex:'#7b513c'},{name:'Noche',hex:'#26353a'}],sizes:['S/M','L/XL'],public:true,badge:'Edición limitada'},
  {slug:'ruana-camila',name:'Ruana Camila',category:'Ruanas',fiber:'Alpaca natural',description:'Cuadros suaves, ligereza y abrigo para acompañar el movimiento diario.',price:349,image:'/media/source-07.webp',gallery:['/media/source-07.webp','/media/source-01.webp','/media/source-02.webp'],colors:[{name:'Cielo',hex:'#9eb6bd'},{name:'Rosa mineral',hex:'#c5a4a2'}],sizes:['Única'],public:true},
  {slug:'panuelo-cory',name:'Pañuelo Cory',category:'Accesorios',fiber:'100% Baby Alpaca',description:'Una pieza ligera, suave y versátil, pensada para viajar y regalar.',price:149,image:'/media/source-01.webp',gallery:['/media/source-01.webp','/media/source-07.webp','/media/source-12.webp'],colors:[{name:'Marfil',hex:'#ded5c6'},{name:'Azul telar',hex:'#55727d'}],sizes:['Única'],public:true},
  {slug:'chalina-filomena',name:'Chalina Filomena',category:'Accesorios',fiber:'100% Alpaca',description:'Abrigo fino y compacto con bordes terminados por manos expertas.',price:179,image:'/media/source-11.webp',gallery:['/media/source-11.webp','/media/source-02.webp','/media/source-01.webp'],colors:[{name:'Arena',hex:'#b79f7c'},{name:'Vino',hex:'#6b2d2c'}],sizes:['Única'],public:true},
  {slug:'manto-archivo',name:'Manto Archivo IV',category:'Archivo privado',fiber:'Baby Alpaca seleccionada',description:'Una pieza de colección disponible únicamente para clientes de la casa.',price:590,image:'/media/source-06.webp',gallery:['/media/source-06.webp','/media/source-03.webp'],colors:[{name:'Origen',hex:'#3e3831'}],sizes:['A medida'],public:false,badge:'Colección privada'}
];

export const productBySlug = (slug: string) => products.find((product) => product.slug === slug);
