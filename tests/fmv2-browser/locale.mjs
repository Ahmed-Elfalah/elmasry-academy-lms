import { getLocale } from '@/context/localeState';
export const useLocale = () => ({locale:getLocale()});
