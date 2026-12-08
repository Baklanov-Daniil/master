import axios, { type AxiosInstance } from 'axios';
import * as t from 'io-ts';
import { decodeOrThrow } from '../utils/decode';

export class HttpClient {
  private client: AxiosInstance;

  constructor(baseURL: string) {
    this.client = axios.create({ baseURL, headers: { Accept: 'application/json' } });
  }

  async getValidated<T extends t.Mixed>(url: string, codec: T, params?: Record<string, any>): Promise<t.TypeOf<T>> {
    const response = await this.client.get(url, { params });
    return decodeOrThrow(codec, response.data);
  }
}