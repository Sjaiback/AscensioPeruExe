const spanish = {
  journal: 'Diario Ascencio',
  title: 'Abrimos nuestro showroom',
  summary: 'Un espacio para conocer de cerca las prendas y el trabajo que da forma a nuestros tejidos.',
  heading: 'Nuestro showroom',
  introduction: 'En Huancayo abrimos las puertas de Ascencio Perú para que puedas tocar las fibras, probarte las prendas y conocer el telar donde toma forma nuestro trabajo.',
  contact: 'Consultar una visita',
  read: 'Leer sobre la apertura',
  back: 'Volver al diario',
  coverAlt: 'Una modelo luce un tejido color mostaza entre las prendas del showroom.',
  tour: 'Conoce el espacio',
  scenes: [
    'Invitados frente a la fachada, bajo el letrero de Ascencio Perú.',
    'Visitantes observan los tejidos y las prendas exhibidas durante la apertura.',
    'Hilos tensados en un telar de madera mientras los invitados observan el trabajo.',
  ],
  opening: 'Así fue la apertura',
  openingDescription: 'Durante la inauguración presentamos varias piezas de la colección. En el video se ve cómo cae cada tejido al llevarlo puesto, entre los percheros del showroom.',
  openingAlt: 'Invitados de la apertura reunidos entre las prendas del showroom.',
  video: 'Video de la presentación de prendas durante la apertura del showroom',
};

const english = {
  journal: 'Ascencio Journal',
  title: 'We opened our showroom',
  summary: 'A space to see our pieces up close and discover the work behind our textiles.',
  heading: 'Our showroom',
  introduction: 'In Huancayo, we opened the doors of Ascencio Perú so you can feel the fibres, try on our pieces and see the loom where our work takes shape.',
  contact: 'Ask about a visit',
  read: 'Read about the opening',
  back: 'Back to the journal',
  coverAlt: 'A model wears a mustard-coloured woven piece among the garments in the showroom.',
  tour: 'A look around the showroom',
  scenes: [
    'Guests outside the showroom beneath the Ascencio Perú sign.',
    'Visitors look at the woven fabrics and garments on display at the opening.',
    'Threads stretched across a wooden loom as guests watch the weaving.',
  ],
  opening: 'At the opening',
  openingDescription: 'We presented several pieces from the collection at the opening. In the video, see how each garment drapes when worn among the showroom racks.',
  openingAlt: 'Guests at the opening gathered among the garments in the showroom.',
  video: 'Video of the garments presented at the showroom opening',
};

export const showroomPath = '/blog/apertura-showroom';
function photo(name: string, width: number, height: number, variants: number[]) {
  const path = `/media/showroom/${name}`;
  return {
    src: `${path}-${width}.webp`,
    width,
    height,
    srcSet: [...variants, width].map(size => `${path}-${size}.webp ${size}w`).join(', '),
  };
}

export const showroomCover = photo('prendas', 2160, 1440, [864, 1440]);
export const showroomScenes = [
  photo('fachada', 1280, 960, [640]),
  photo('visita', 1280, 960, [640]),
  photo('telar', 1280, 960, [640]),
];
export const showroomOpening = photo('apertura', 1800, 1200, [900]);
export function showroomCopy(locale: string) {
  return locale === 'es' ? spanish : english;
}
