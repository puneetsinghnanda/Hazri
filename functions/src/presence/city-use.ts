// cityUse/{id} (01-accounts §5.2, 07-simran §5.4): the cities beyond the 92
// that some profile has named. The globe and a built-in group's globe count
// the 92 and these, so a city from the world's list or one typed by hand
// shows on the globe without counting 34,000 cities every two minutes.
// Written with the profile (create, change of city, added by the admin) and
// never removed: a city nobody names any more costs two count() reads and
// shows nothing, since a city counted at 0 is left out.
import type { Firestore, Transaction } from 'firebase-admin/firestore';
import { FieldValue } from 'firebase-admin/firestore';
import { CITIES, CORE_CITY_IDS, City, cityOf } from '../reference';

/** A document id may not hold `/`, and a `tz:` id does (tz:America/Sao_Paulo). */
export const cityUseDocId = (cityId: string) => cityId.replace(/\//g, '~');

/** Notes [cityId] in the same transaction as the profile that names it; the 92 need no note. */
export function noteCityUse(db: Firestore, tx: Transaction, cityId: string): void {
  if (CORE_CITY_IDS.has(cityId) || !cityOf(cityId)) return;
  tx.set(db.doc(`cityUse/${cityUseDocId(cityId)}`), { cityId, lastAt: FieldValue.serverTimestamp() });
}

/** The cities to count: the 92, then every other city a profile has named. */
export async function citiesToCount(db: Firestore): Promise<City[]> {
  const used = await db.collection('cityUse').select('cityId').get();
  const extra = used.docs
    .map((d) => d.get('cityId') as unknown)
    .filter((id): id is string => typeof id === 'string' && !CORE_CITY_IDS.has(id))
    .map((id) => cityOf(id))
    .filter((c): c is City => c !== undefined);
  return [...CITIES, ...extra];
}
