// docs/vichar-content.md Questions (owner, 2026-12-02): every story the app
// reads carries its three questions and the quiz topic its button opens.
import { SITE_VICHAR } from '../../src/routes/misc';

describe('the bundled stories carry their questions', () => {
  it('all 102, three each, the right answer among four options', () => {
    expect(SITE_VICHAR).toHaveLength(102);
    for (const e of SITE_VICHAR) {
      expect(e.quiz).toHaveLength(3);
      for (const q of e.quiz ?? []) {
        expect(q.options).toHaveLength(4);
        expect(q.answer).toBeGreaterThanOrEqual(0);
        expect(q.answer).toBeLessThan(4);
        expect(q.why.length).toBeGreaterThan(0);
      }
      expect(e.quizTopic).toMatch(/^[a-z0-9-]+$/);
    }
  });
  it('Sri Guru Arjan Dev Ji Prakash Purab opens his own quiz', () => {
    const e = SITE_VICHAR.find((x) => x.id === 'prakash-purab-guru-arjan-dev-ji');
    expect(e?.quizTopic).toBe('guru-arjan-dev-ji');
    expect(e?.quiz?.[1].question).toBe('Why was Sri Harmandir Sahib given a door on every side?');
  });
});
