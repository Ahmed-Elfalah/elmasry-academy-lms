import { useEffect, useId, useRef, useState } from 'react';
import type { KeyboardEvent } from 'react';
import { Check, ChevronDown, Search } from 'lucide-react';

interface SearchableSelectOption {
  value: string;
  label: string;
  searchText?: string;
}

interface SearchableSelectProps {
  label: string;
  value: string;
  onChange: (value: string) => void;
  options: SearchableSelectOption[];
  placeholder: string;
  searchPlaceholder: string;
  emptyMessage: string;
  noResultsMessage?: string;
  disabled?: boolean;
  required?: boolean;
  hint?: string;
}

export function SearchableSelect({
  label, value, onChange, options, placeholder, searchPlaceholder,
  emptyMessage, noResultsMessage, disabled = false, required = false, hint,
}: SearchableSelectProps) {
  const generatedId = useId().replace(/:/g, '');
  const rootRef = useRef<HTMLDivElement>(null);
  const triggerRef = useRef<HTMLButtonElement>(null);
  const searchRef = useRef<HTMLInputElement>(null);
  const listRef = useRef<HTMLDivElement>(null);
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState('');
  const labelId = generatedId + '-label';
  const listId = generatedId + '-listbox';
  const selected = options.find(option => option.value === value);
  const normalizedQuery = query.trim().toLocaleLowerCase();
  const filtered = normalizedQuery
    ? options.filter(option => (option.searchText ?? option.label).toLocaleLowerCase().includes(normalizedQuery))
    : options;

  useEffect(() => {
    if (!open) return;
    const closeOutside = (event: MouseEvent) => {
      if (!rootRef.current?.contains(event.target as Node)) {
        setOpen(false);
        setQuery('');
      }
    };
    document.addEventListener('mousedown', closeOutside);
    setQuery('');
    searchRef.current?.focus();
    return () => document.removeEventListener('mousedown', closeOutside);
  }, [open]);

  const close = () => {
    setOpen(false);
    setQuery('');
    triggerRef.current?.focus();
  };

  const choose = (nextValue: string) => {
    onChange(nextValue);
    close();
  };

  const onSearchKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      close();
    } else if (event.key === 'ArrowDown') {
      event.preventDefault();
      listRef.current?.querySelector<HTMLButtonElement>('[role="option"]')?.focus();
    } else if (event.key === 'Enter') {
      event.preventDefault();
      if (filtered.length === 1) choose(filtered[0].value);
    }
  };

  const onOptionKeyDown = (event: KeyboardEvent<HTMLButtonElement>, index: number) => {
    const items = listRef.current?.querySelectorAll<HTMLButtonElement>('[role="option"]');
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      items?.[Math.min(index + 1, (items.length ?? 1) - 1)]?.focus();
    } else if (event.key === 'ArrowUp') {
      event.preventDefault();
      if (index === 0) searchRef.current?.focus();
      else items?.[index - 1]?.focus();
    } else if (event.key === 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      close();
    }
  };

  return (
    <div className="space-y-1.5">
      <label id={labelId} className="block text-sm font-medium text-obsidian-100">
        {label}{required && <span className="text-rose-400 ms-1">*</span>}
      </label>
      <div ref={rootRef} className="relative">
        <button
          ref={triggerRef}
          type="button"
          role="combobox"
          aria-labelledby={labelId}
          aria-label={label}
          aria-haspopup="listbox"
          aria-expanded={open}
          aria-required={required}
          aria-controls={open ? listId : undefined}
          disabled={disabled}
          onClick={() => setOpen(current => !current)}
          onKeyDown={event => {
            if (event.key === 'ArrowDown' || event.key === 'Enter' || event.key === ' ') {
              event.preventDefault();
              setOpen(true);
            } else if (event.key === 'Escape' && open) {
              event.preventDefault();
              event.stopPropagation();
              close();
            }
          }}
          className="input-base flex w-full items-center justify-between gap-3 text-right disabled:opacity-50 disabled:cursor-not-allowed"
        >
          <span className={selected ? 'min-w-0 truncate text-obsidian-100' : 'min-w-0 truncate text-obsidian-400'}>
            {selected?.label ?? placeholder}
          </span>
          <ChevronDown size={17} className={'shrink-0 text-obsidian-300 transition-transform ' + (open ? 'rotate-180' : '')} />
        </button>

        {open && (
          <div className="absolute inset-x-0 top-full z-[70] mt-2 rounded-xl border border-obsidian-500/60 bg-obsidian-800 p-2 shadow-2xl">
            <div className="relative mb-2">
              <Search size={15} className="absolute right-3 top-1/2 -translate-y-1/2 text-obsidian-400 pointer-events-none" />
              <input
                ref={searchRef}
                type="search"
                role="searchbox"
                aria-label={searchPlaceholder}
                placeholder={searchPlaceholder}
                value={query}
                onChange={event => setQuery(event.target.value)}
                onKeyDown={onSearchKeyDown}
                className="w-full rounded-lg border border-obsidian-500/50 bg-obsidian-900 py-2 pe-9 ps-3 text-sm text-white placeholder:text-obsidian-400 outline-none focus:border-azure-brand"
              />
            </div>
            <div ref={listRef} id={listId} role="listbox" aria-label={label} className="max-h-56 overflow-y-auto">
              {options.length === 0 ? (
                <p role="status" className="px-3 py-3 text-center text-xs text-obsidian-300">{emptyMessage}</p>
              ) : filtered.length > 0 ? filtered.map((option, index) => (
                <button
                  key={option.value}
                  type="button"
                  role="option"
                  aria-selected={option.value === value}
                  onClick={() => choose(option.value)}
                  onKeyDown={event => onOptionKeyDown(event, index)}
                  className="flex w-full items-center justify-between gap-3 rounded-lg px-3 py-2.5 text-right text-sm text-obsidian-100 transition-colors hover:bg-obsidian-700 focus:bg-obsidian-700 focus:outline-none"
                >
                  <span className="min-w-0 break-words">{option.label}</span>
                  {option.value === value && <Check size={16} className="shrink-0 text-emerald-light" />}
                </button>
              )) : (
                <p role="status" className="px-3 py-3 text-center text-xs text-obsidian-300">{noResultsMessage ?? emptyMessage}</p>
              )}
            </div>
          </div>
        )}
      </div>
      {hint && <p className="text-xs text-obsidian-300">{hint}</p>}
    </div>
  );
}
