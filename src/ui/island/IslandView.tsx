import { useEffect, useRef, useState } from 'react';
import type { Country } from '../../engine/generator/types';
import { NoIsland } from './NoIsland';
import { createIsland, type Focus, type Island, type PieceState } from './scene';

type Props = { country: Country; pieces: Record<string, PieceState>; preview: string | null; names: Record<string, string>; focus: Focus };

export default function IslandView({ country, pieces, preview, names, focus }: Props) {
  const host = useRef<HTMLDivElement>(null), island = useRef<Island | null>(null), [failed, setFailed] = useState(false), first = useRef(true);
  useEffect(() => {
    try { island.current = createIsland(host.current!, country); } catch { host.current?.replaceChildren(); setFailed(true); return; }
    first.current = true;
    return () => { island.current?.dispose(); island.current = null; };
  }, [country]);
  useEffect(() => { island.current?.update(pieces, preview, names); }, [country, pieces, preview, names]);
  useEffect(() => { if (first.current) { first.current = false; return; } island.current?.focus(focus); }, [focus]);
  return <div className="island" ref={host}>{failed && <NoIsland />}</div>;
}
