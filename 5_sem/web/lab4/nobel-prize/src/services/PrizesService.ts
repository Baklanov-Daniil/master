import { HttpClient } from './HttpClient';
import { PrizesResponseCodec} from '../schemas/nobelSchemas';
import type { RawPrize } from '../schemas/nobelSchemas';

export interface PrizeRow {
  category: string;
  date: string;
  grant: string;
}

export class PrizesService {
  private client: HttpClient;

  constructor() {
    this.client = new HttpClient('https://api.nobelprize.org/2.0');
  }

  async fetchAllPrizes(): Promise<PrizeRow[]> {
    const data = await this.client.getValidated('/nobelPrizes', PrizesResponseCodec);
    
    const list = data.nobelPrizes ?? data.prizes ?? [];
    
    return list.map((p: RawPrize) => ({
      category: p.category?.en ?? 'Неизвестно', 
      date: String(p.awardYear ?? p.year ?? 'Неизвестно'),
      grant: p.prizeAmount != null ? `${p.prizeAmount.toLocaleString('ru-RU')} SEK` : 'Неизвестно',
    }));
  }
}