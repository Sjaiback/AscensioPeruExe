import Image from 'next/image';

type Props = {
  image: {src: string; srcSet: string; width: number; height: number};
  alt: string;
  sizes: string;
  className?: string;
  priority?: boolean;
};

export function ShowroomPhoto({image, alt, sizes, className, priority = false}: Props) {
  const {srcSet, ...fallback} = image;

  return (
    <picture>
      <source type="image/webp" srcSet={srcSet} sizes={sizes}/>
      <Image {...fallback} alt={alt} className={className} unoptimized
        loading={priority ? 'eager' : 'lazy'} fetchPriority={priority ? 'high' : undefined}/>
    </picture>
  );
}
