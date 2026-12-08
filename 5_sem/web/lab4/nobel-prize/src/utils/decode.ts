import * as t from 'io-ts';
import { pipe } from 'fp-ts/lib/function';
import * as E from 'fp-ts/Either';

export function decodeOrThrow<T extends t.Mixed>(codec: T, data: unknown): t.TypeOf<T> {
  const result = codec.decode(data);
  
  return pipe(
    result,
    E.getOrElseW(() => {
      throw new Error('Данные API не соответствуют схеме')
    })
  );
}