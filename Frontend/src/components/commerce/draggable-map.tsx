'use client';

import {Crosshair, Move} from 'lucide-react';
import {useEffect, useRef, useState} from 'react';
import type {Map, Marker} from 'leaflet';

type Props = {lat:number; lon:number; onPositionChange:(lat:number,lon:number)=>void};

export function DraggableMap({lat,lon,onPositionChange}:Props) {
  const nodeRef = useRef<HTMLDivElement>(null);
  const mapRef = useRef<Map|null>(null);
  const markerRef = useRef<Marker|null>(null);
  const [position,setPosition] = useState({lat,lon});

  useEffect(()=>{if(markerRef.current) markerRef.current.setLatLng([lat,lon]); if(mapRef.current) mapRef.current.setView([lat,lon]);},[lat,lon]);
  useEffect(()=>{
    let cancelled=false;
    void import('leaflet').then(({default:L})=>{
      if(cancelled||!nodeRef.current)return;
      const icon=L.icon({iconUrl:'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon.png',iconRetinaUrl:'https://unpkg.com/leaflet@1.9.4/dist/images/marker-icon-2x.png',shadowUrl:'https://unpkg.com/leaflet@1.9.4/dist/images/marker-shadow.png',iconSize:[25,41],iconAnchor:[12,41]});
      const map=L.map(nodeRef.current,{zoomControl:true,scrollWheelZoom:true}).setView([lat,lon],15);
      L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',{attribution:'© OpenStreetMap contributors',maxZoom:19}).addTo(map);
      const marker=L.marker([lat,lon],{icon,draggable:true}).addTo(map);
      marker.bindPopup('Arrastra este marcador para ajustar tu dirección.').openPopup();
      marker.on('dragend',()=>{const p=marker.getLatLng();setPosition({lat:p.lat,lon:p.lng});onPositionChange(p.lat,p.lng);});
      mapRef.current=map;markerRef.current=marker; window.setTimeout(()=>map.invalidateSize(),100);
    });
    return()=>{cancelled=true;if(mapRef.current){mapRef.current.remove();mapRef.current=null;markerRef.current=null;}};
  // The map instance is intentionally created once; coordinate updates move the marker above.
  // eslint-disable-next-line react-hooks/exhaustive-deps
  },[]);
  return <div className="draggable-map-wrap"><div ref={nodeRef} className="draggable-map"/><div className="draggable-map-help"><Move size={14}/><span>Arrastra el marcador para ajustar el punto exacto</span><span className="draggable-coords"><Crosshair size={13}/>{position.lat.toFixed(5)}, {position.lon.toFixed(5)}</span></div></div>;
}
