import * as t from 'io-ts';

const CategoryCodec = t.type({
  en: t.string,
  no: t.union([t.string, t.undefined]),
  se: t.union([t.string, t.undefined])
});

export const PrizeRawCodec = t.type({
  category: CategoryCodec, 
  awardYear: t.union([t.number, t.string]),
  year: t.union([t.number, t.string, t.undefined]),
  prizeAmount: t.union([t.number, t.undefined])
});

export const PrizesResponseCodec = t.type({
  nobelPrizes: t.array(PrizeRawCodec),
  prizes: t.union([t.array(PrizeRawCodec), t.undefined])
});

const BirthCodec = t.type({
  date: t.union([t.string, t.undefined]),
  year: t.union([t.number, t.string, t.undefined])
});

const LaureateRawCodec = t.type({
  id: t.union([t.string, t.undefined]),
  knownName: t.union([t.type({ en: t.string }), t.undefined]),
  fullName: t.union([t.type({ en: t.string }), t.undefined]),
  birth: t.union([BirthCodec, t.undefined]),
  nobelPrizes: t.union([t.array(t.unknown), t.undefined])
});

export const LaureatesResponseCodec = t.type({
  laureates: t.array(LaureateRawCodec)
});

export type RawPrize = t.TypeOf<typeof PrizeRawCodec>;
export type RawLaureate = t.TypeOf<typeof LaureateRawCodec>;