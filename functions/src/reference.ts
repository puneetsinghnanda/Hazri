// Reference lists generated from the app's own sources (never typed):
// cities.json by tools/content_pipeline/build_content_db.py, the same ids as
// content.db's `city` table (01-accounts §5.2), and banis.json from content.db
// (scripts/gen_banis.py).
import citiesJson from './cities.json';
import banisJson from './banis.json';

export interface City {
  id: string;
  country: string;
  state: string | null;
  /** English name; for a `tz:` id, the zone's name (Asia/Kolkata). */
  name?: string;
}
export interface Bani {
  id: string;
  en: string;
  pa: string;
  hi: string;
  defaultSlot: string;
}

type Row = [string, string, string];
const cityLists = citiesJson as { core: Row[]; world: Row[]; tz: Row[] };
const toCity = ([id, country, name]: Row): City => ({ id, country, state: null, name });

/** The 92 cities the globe always counts (07-simran §5.4). */
export const CITIES: readonly City[] = cityLists.core.map(toCity);
export const BANIS: readonly Bani[] = banisJson as Bani[];

/**
 * Every id a profile may carry (01-accounts §5.2): the 92, the world's cities
 * of 15,000 people or more (`g<geonameid>`), and a time zone's point for a
 * city typed by hand (`tz:<zone>`).
 */
const cityById = new Map<string, City>(
  [...cityLists.core, ...cityLists.world, ...cityLists.tz].map((r) => [r[0], toCity(r)]),
);
const baniById = new Map(BANIS.map((b) => [b.id, b]));

export function isCityId(id: string): boolean {
  return cityById.has(id);
}
/** A city typed by hand, placed at its phone's time zone's point (01-accounts §5.2). */
export function isTypedCityId(id: string): boolean {
  return id.startsWith('tz:') && cityById.has(id);
}
export function cityOf(id: string): City | undefined {
  return cityById.get(id);
}
/** The listed cities, core first then the world's by population, for the admin's search. */
export const LISTED_CITIES: readonly City[] = [...cityLists.core, ...cityLists.world].map(toCity);
export const TIME_ZONES: readonly City[] = cityLists.tz.map(toCity);
export const CORE_CITY_IDS: ReadonlySet<string> = new Set(CITIES.map((c) => c.id));
export function isBaniId(id: unknown): id is string {
  return typeof id === 'string' && baniById.has(id);
}
export function baniName(id: string, locale: string): string {
  const b = baniById.get(id);
  if (!b) return id;
  return locale === 'pa' ? b.pa : locale === 'hi' ? b.hi : b.en;
}
/** The state key a city is filed under on the globe (`<country>-XX` until the pipeline adds states). */
export function stateKeyOf(c: City): string {
  return c.state ?? `${c.country}-XX`;
}
