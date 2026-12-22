import type { CSSProperties } from 'react';
import { useEffect, useMemo, useState } from 'react';
import { Input, RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

export type UiLang = 'en' | 'ru';

export type EliteOfferStatic = {
  name: string;
  category: string;
  desc: string;
  item_desc?: string;
  preview?: string | null;
};

export type EliteShopStaticData = {
  categories?: string[];
  standard_meta?: Record<string, EliteOfferStatic>;
};

export type EliteOfferRaw = {
  id: string;
  name?: string;
  category?: string;
  desc?: string;
  item_desc?: string;
  cost: number;
  stock: number;
  is_custom?: BooleanLike;
  added_by?: string;
  preview?: string | null;
};

export type EliteOffer = {
  id: string;
  name: string;
  category: string;
  desc: string;
  item_desc?: string;
  cost: number;
  stock: number;
  is_custom?: BooleanLike;
  added_by?: string;
  preview?: string | null;
};

export type HeldStockItem = {
  ref: string;
  name: string;
  suggested_price: number;
  refusal: string | null;
};

export type EliteShopData = {
  lang?: UiLang;
  cash: number;
  categories?: string[];
  standard_meta?: Record<string, EliteOfferStatic>;
  offers: EliteOfferRaw[];
  can_manage_custom?: BooleanLike;
  held_items?: HeldStockItem[];
};

// Parchment theme tokens (matches Goldface.tsx & RuneInsurance.tsx)
const SERIF = '"Lora", Georgia, serif';
const FONT_SMALL = 'var(--p-font-small)';
const FONT_BODY = 'var(--p-font-body)';
const FONT_LEAD = 'var(--p-font-lead)';
const INK = 'var(--p-ink)';
const INK_SOFT = 'var(--p-ink-soft)';
const INK_FAINT = 'var(--p-ink-faint)';
const PARCHMENT_SHADOW = 'var(--p-bg-shadow)';
const SEAL_RED = 'var(--p-seal-red)';
const SEAL_GREEN = 'var(--p-seal-green)';
const SEAL_AMBER = 'var(--p-seal-amber)';
const BUTTON_BG = 'var(--p-button-bg)';
const TITLE = 'var(--p-title)';
const TITLE_FONT = 'var(--p-title-font)';
const CARD_BG = 'var(--p-card-bg)';
const CARD_SHADOW = 'var(--p-card-shadow)';
const TAB_ACTIVE_BG = 'var(--p-tab-active-bg)';

const ALL_CATEGORY = 'All';

const CATEGORY_RU: Record<string, string> = {
  All: 'Все',
  Rings: 'Кольца',
  Amulets: 'Амулеты',
  Weapons: 'Оружие',
  Armor: 'Доспехи',
  Elixirs: 'Эликсиры',
  Scrolls: 'Свитки',
  Custom: 'Особые',
};

const t = (lang: UiLang, en: string, ru: string) => (lang === 'ru' ? ru : en);

const categoryLabel = (cat: string, lang: UiLang) =>
  lang === 'ru' ? CATEGORY_RU[cat] || cat : cat;

const pageStyle: CSSProperties = {
  display: 'flex',
  flexDirection: 'column',
  height: '100%',
  padding: '16px 22px 18px 22px',
  fontFamily: SERIF,
  color: INK,
  fontSize: FONT_BODY,
  lineHeight: 1.45,
  boxSizing: 'border-box',
};

const titleStyle: CSSProperties = {
  textAlign: 'center',
  fontSize: '21px',
  fontWeight: 'bold',
  fontFamily: TITLE_FONT,
  color: TITLE,
  margin: '0 0 2px 0',
  letterSpacing: '0.5px',
};

const subtitleStyle: CSSProperties = {
  textAlign: 'center',
  color: INK_SOFT,
  fontStyle: 'italic',
  fontSize: FONT_SMALL,
  marginBottom: '8px',
};

const rulerStyle: CSSProperties = {
  height: '1px',
  background: `linear-gradient(90deg, transparent 0%, ${INK_FAINT} 18%, ${INK_FAINT} 82%, transparent 100%)`,
  border: 'none',
  margin: '6px 0 10px 0',
  flexShrink: 0,
};

const ledgerStripStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  justifyContent: 'space-between',
  gap: '12px',
  background: CARD_BG,
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  padding: '7px 14px',
  marginBottom: '10px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
  flexShrink: 0,
};

const tabBarStyle: CSSProperties = {
  display: 'flex',
  flexWrap: 'wrap',
  gap: '5px',
  alignItems: 'center',
  marginBottom: '10px',
  flexShrink: 0,
};

const tabStyle = (active: boolean): CSSProperties => ({
  fontFamily: SERIF,
  fontSize: FONT_BODY,
  padding: '3px 10px',
  color: active ? INK : INK_SOFT,
  background: active ? TAB_ACTIVE_BG : 'transparent',
  border: `1px solid ${active ? INK_SOFT : INK_FAINT}`,
  borderRadius: '2px',
  cursor: 'pointer',
  fontWeight: active ? 'bold' : 'normal',
  whiteSpace: 'nowrap',
});

const splitLayoutStyle: CSSProperties = {
  display: 'flex',
  gap: '14px',
  flex: 1,
  minHeight: 0,
};

const listPaneStyle: CSSProperties = {
  flex: '1 1 56%',
  minWidth: 0,
  overflowY: 'auto',
  paddingRight: '4px',
  borderRight: `1px solid ${PARCHMENT_SHADOW}`,
};

const detailPaneStyle: CSSProperties = {
  flex: '0 0 42%',
  display: 'flex',
  flexDirection: 'column',
  background: CARD_BG,
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  padding: '14px 16px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
  overflowY: 'auto',
};

const itemRowStyle = (selected: boolean, soldOut: boolean): CSSProperties => ({
  display: 'flex',
  alignItems: 'center',
  gap: '10px',
  padding: '7px 8px',
  marginBottom: '4px',
  background: selected ? TAB_ACTIVE_BG : 'transparent',
  border: selected ? `1px solid ${INK_SOFT}` : `1px solid transparent`,
  borderBottom: selected ? `1px solid ${INK_SOFT}` : `1px dashed ${PARCHMENT_SHADOW}`,
  borderRadius: '2px',
  cursor: 'pointer',
  opacity: soldOut ? 0.55 : 1,
  transition: 'background-color 80ms linear',
});

const thumbBoxStyle: CSSProperties = {
  width: '36px',
  height: '36px',
  flexShrink: 0,
  display: 'flex',
  alignItems: 'center',
  justifyContent: 'center',
  background: 'rgba(0, 0, 0, 0.08)',
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
};

const previewBoxStyle: CSSProperties = {
  width: '84px',
  height: '84px',
  margin: '0 auto 10px auto',
  display: 'flex',
  alignItems: 'center',
  justifyContent: 'center',
  background: 'rgba(0, 0, 0, 0.1)',
  border: `1px solid ${INK_SOFT}`,
  borderRadius: '3px',
  boxShadow: `inset 0 0 8px ${CARD_SHADOW}`,
};

const inkButtonStyle = (opts: { color?: string; disabled?: boolean; compact?: boolean } = {}): CSSProperties => {
  const col = opts.color || INK;
  return {
    fontFamily: SERIF,
    fontSize: opts.compact ? FONT_BODY : FONT_LEAD,
    fontWeight: 'bold',
    padding: opts.compact ? '3px 10px' : '6px 14px',
    color: col,
    background: opts.disabled ? 'transparent' : BUTTON_BG,
    border: opts.disabled ? `1px dashed ${INK_FAINT}` : `1px solid ${col}`,
    borderRadius: '2px',
    cursor: opts.disabled ? 'default' : 'pointer',
    opacity: opts.disabled ? 0.65 : 1,
    width: opts.compact ? 'auto' : '100%',
  };
};

const badgeStyle = (color: string): CSSProperties => ({
  display: 'inline-block',
  fontSize: FONT_SMALL,
  color,
  border: `1px solid ${color}`,
  borderRadius: '2px',
  padding: '0 6px',
  lineHeight: 1.4,
  whiteSpace: 'nowrap',
});

const stripHtml = (raw?: string): string => {
  if (!raw) return '';
  return raw
    .replace(/<\/?br\s*\/?>/gi, '\n')
    .replace(/<[^>]+>/g, '')
    .replace(/\u200e/g, '')
    .trim();
};

export const EliteShopCatalog = (props: {
  data: EliteShopData;
  staticData?: EliteShopStaticData;
  lang?: UiLang;
  act: (action: string, params?: Record<string, unknown>) => void;
  cashHint?: string;
  hideHeader?: boolean;
}) => {
  const { data, staticData, act, cashHint, hideHeader } = props;
  const lang: UiLang = props.lang || (data.lang === 'ru' ? 'ru' : 'en');
  const [selectedCategory, setSelectedCategory] = useState<string>(ALL_CATEGORY);
  const [search, setSearch] = useState<string>('');
  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [confirmation, setConfirmation] = useState<Pick<
    EliteOffer,
    'id' | 'cost'
  > | null>(null);
  const [showCustomForm, setShowCustomForm] = useState<boolean>(false);
  const [customPrice, setCustomPrice] = useState<number>(250);
  const [customDesc, setCustomDesc] = useState<string>('');
  const [selectedHeldRef, setSelectedHeldRef] = useState<string | null>(null);

  const canManage = !!data.can_manage_custom;
  const heldItems = data.held_items || [];
  const validHeld = heldItems.filter((item) => !item.refusal);
  const activeHeld =
    validHeld.find((item) => item.ref === selectedHeldRef) || validHeld[0] || null;

  useEffect(() => {
    if (activeHeld) {
      setCustomPrice(activeHeld.suggested_price || 250);
    }
  }, [activeHeld?.ref]);

  const rawCategories = staticData?.categories || data.categories || [];
  const standardMeta = staticData?.standard_meta || data.standard_meta || {};

  const categories = useMemo(
    () => [ALL_CATEGORY, ...rawCategories],
    [rawCategories],
  );

  const mergedOffers: EliteOffer[] = useMemo(() => {
    return (data.offers || []).map((offer) => {
      const meta = !offer.is_custom ? standardMeta[offer.id] : undefined;
      return {
        id: offer.id,
        name: offer.name || meta?.name || offer.id,
        category: offer.category || meta?.category || 'Custom',
        desc: offer.desc ?? meta?.desc ?? '',
        item_desc: offer.item_desc ?? meta?.item_desc,
        cost: offer.cost,
        stock: offer.stock,
        is_custom: offer.is_custom,
        added_by: offer.added_by,
        preview: offer.preview !== undefined ? offer.preview : meta?.preview,
      };
    });
  }, [data.offers, standardMeta]);

  const filteredOffers = useMemo(() => {
    const query = search.trim().toLowerCase();
    return mergedOffers.filter((offer) => {
      if (selectedCategory !== ALL_CATEGORY && offer.category !== selectedCategory) {
        return false;
      }
      if (!query) return true;
      return (
        offer.name.toLowerCase().includes(query) ||
        offer.desc.toLowerCase().includes(query) ||
        offer.category.toLowerCase().includes(query) ||
        categoryLabel(offer.category, 'ru').toLowerCase().includes(query)
      );
    });
  }, [mergedOffers, selectedCategory, search]);

  const selectedOffer = useMemo(() => {
    if (!filteredOffers.length) return null;
    const found = filteredOffers.find((offer) => offer.id === selectedId);
    return found || filteredOffers[0];
  }, [filteredOffers, selectedId]);

  useEffect(() => {
    setConfirmation(null);
  }, [selectedOffer?.id, selectedOffer?.cost]);

  const cash = data.cash || 0;
  const confirming =
    confirmation !== null &&
    confirmation.id === selectedOffer?.id &&
    confirmation.cost === selectedOffer.cost;

  const canBuy = (offer: EliteOffer) => offer.stock !== 0 && cash >= offer.cost;

  const handlePurchase = (offer: EliteOffer) => {
    if (!canBuy(offer)) return;
    if (offer.cost >= 500 && !confirming) {
      setConfirmation({ id: offer.id, cost: offer.cost });
      return;
    }
    setConfirmation(null);
    act('elite_shop_buy', { id: offer.id, price: offer.cost });
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', flex: 1, minHeight: 0 }}>
      {!hideHeader && (
        <>
          <div style={titleStyle}>
            {t(lang, 'TREASURY ELITE ARMORY', 'СОКРОВИЩНИЦА КАЗНЫ ГРАДА')}
          </div>
          <div style={subtitleStyle}>
            {t(
              lang,
              'Paid in hard coin — 100% flows directly into the City Treasury coffers.',
              'Оплата звонкой монетой — все средства поступают напрямую в казну града.',
            )}
          </div>
          <div style={rulerStyle} />

          <div style={ledgerStripStyle}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
              <span>
                <span style={{ color: INK_SOFT }}>
                  {t(lang, 'Your Coins Loaded:', 'Ваши монеты:')}{' '}
                </span>
                <b style={{ color: cash > 0 ? SEAL_GREEN : INK_SOFT, fontSize: FONT_LEAD }}>
                  {cash} {t(lang, 'amna', 'амнов')}
                </b>
              </span>
              <button
                type="button"
                style={inkButtonStyle({ compact: true, disabled: cash <= 0 })}
                disabled={cash <= 0}
                onClick={() => act('return_cash')}
              >
                {t(lang, 'Return Change', 'Забрать сдачу')}
              </button>
            </div>
            <div style={{ fontSize: FONT_SMALL, color: INK_SOFT, fontStyle: 'italic' }}>
              {t(lang, '100% goes to the City Treasury', '100% вклада идёт в казну града')}
            </div>
          </div>
        </>
      )}

      {!!cashHint && (
        <div
          style={{
            fontSize: FONT_SMALL,
            color: INK_SOFT,
            fontStyle: 'italic',
            marginBottom: '6px',
            flexShrink: 0,
          }}
        >
          {cashHint}
        </div>
      )}

      {/* Search & Category Tabs */}
      <div
        style={{
          display: 'flex',
          alignItems: 'center',
          gap: '8px',
          marginBottom: '8px',
          flexShrink: 0,
        }}
      >
        <span style={{ color: INK_SOFT, whiteSpace: 'nowrap' }}>
          {t(lang, 'Search:', 'Поиск:')}
        </span>
        <Input
          value={search}
          onChange={(value: string) => setSearch(value)}
          placeholder={t(
            lang,
            'Filter by name, stat, or effect...',
            'Фильтр по названию, стату или эффекту...',
          )}
          width="280px"
        />
        {!!search && (
          <button type="button" style={tabStyle(false)} onClick={() => setSearch('')}>
            {t(lang, 'Clear', 'Сброс')}
          </button>
        )}
        <span style={{ marginLeft: 'auto', color: INK_SOFT, fontSize: FONT_SMALL }}>
          {t(
            lang,
            `Showing ${filteredOffers.length} of ${mergedOffers.length}`,
            `Показано ${filteredOffers.length} из ${mergedOffers.length}`,
          )}
        </span>
      </div>

      <div style={tabBarStyle}>
        {categories.map((cat) => (
          <button
            key={cat}
            type="button"
            style={tabStyle(selectedCategory === cat)}
            onClick={() => setSelectedCategory(cat)}
          >
            {categoryLabel(cat, lang)}
          </button>
        ))}
        {canManage && (
          <button
            type="button"
            style={{
              ...inkButtonStyle({
                compact: true,
                color: showCustomForm ? SEAL_AMBER : TITLE,
              }),
              marginLeft: 'auto',
            }}
            onClick={() => setShowCustomForm((prev) => !prev)}
          >
            {showCustomForm
              ? t(lang, 'Close Custom Stocking', 'Скрыть форму выставления')
              : t(lang, '+ Stock Held Item', '+ Выставить предмет')}
          </button>
        )}
      </div>

      {/* Official Custom Stock Form (Merchant / Banker / Burgmeister / Councilor) */}
      {canManage && showCustomForm && (
        <div
          style={{
            background: CARD_BG,
            border: `1px solid ${INK_SOFT}`,
            borderRadius: '2px',
            padding: '8px 12px',
            marginBottom: '10px',
            boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
            flexShrink: 0,
          }}
        >
          {validHeld.length === 0 ? (
            <div style={{ fontSize: FONT_SMALL, color: INK_SOFT, fontStyle: 'italic' }}>
              {t(
                lang,
                'Hold an eligible item in your hand to add it to Custom Armory stock. (Custom items are not replenished by restock crates.)',
                'Возьмите подходящий предмет в руку, чтобы выставить его в раздел «Особые». (Такие вещи не пополняются ящиком поставок.)',
              )}
            </div>
          ) : (
            <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: '8px' }}>
              <div style={{ display: 'flex', gap: '4px', flexWrap: 'wrap' }}>
                {validHeld.map((item) => (
                  <button
                    key={item.ref}
                    type="button"
                    style={tabStyle(activeHeld?.ref === item.ref)}
                    onClick={() => setSelectedHeldRef(item.ref)}
                  >
                    {item.name}
                  </button>
                ))}
              </div>
              <span style={{ color: INK_SOFT, fontSize: FONT_SMALL }}>
                {t(lang, 'Price:', 'Цена:')}
              </span>
              <RestrictedInput
                minValue={10}
                maxValue={50000}
                value={customPrice}
                onChange={(val) => setCustomPrice(val)}
                width="75px"
              />
              <Input
                value={customDesc}
                onChange={(val: string) => setCustomDesc(val)}
                placeholder={t(lang, 'Optional note...', 'Примечание (необязательно)...')}
                width="180px"
              />
              <button
                type="button"
                style={inkButtonStyle({
                  compact: true,
                  color: SEAL_GREEN,
                  disabled: !activeHeld || customPrice < 10,
                })}
                disabled={!activeHeld || customPrice < 10}
                onClick={() => {
                  if (!activeHeld) return;
                  act('add_custom_offer', {
                    ref: activeHeld.ref,
                    cost: customPrice,
                    desc: customDesc,
                  });
                  setCustomDesc('');
                }}
              >
                {t(lang, 'Add to Custom Stock', 'Выставить на продажу')}
              </button>
            </div>
          )}
        </div>
      )}

      {/* Main Split View: Catalog List + Item Preview */}
      <div style={splitLayoutStyle}>
        <div style={listPaneStyle}>
          {filteredOffers.length === 0 ? (
            <div
              style={{
                textAlign: 'center',
                color: INK_SOFT,
                fontStyle: 'italic',
                padding: '32px 12px',
              }}
            >
              {t(lang, 'No wares match your search.', 'Подходящих позиций не найдено.')}
            </div>
          ) : (
            filteredOffers.map((offer) => {
              const isSelected = selectedOffer?.id === offer.id;
              const soldOut = offer.stock === 0;
              const affordable = cash >= offer.cost;
              return (
                <div
                  key={offer.id}
                  style={itemRowStyle(isSelected, soldOut)}
                  onClick={() => setSelectedId(offer.id)}
                >
                  <div style={thumbBoxStyle}>
                    {offer.preview ? (
                      <img
                        src={offer.preview}
                        alt={offer.name}
                        style={{
                          width: '32px',
                          height: '32px',
                          imageRendering: 'pixelated',
                          objectFit: 'contain',
                        }}
                      />
                    ) : (
                      <span style={{ color: INK_FAINT, fontSize: FONT_SMALL }}>?</span>
                    )}
                  </div>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div
                      style={{
                        fontWeight: 'bold',
                        overflow: 'hidden',
                        textOverflow: 'ellipsis',
                        whiteSpace: 'nowrap',
                      }}
                    >
                      {offer.name}
                    </div>
                    <div
                      style={{
                        fontSize: FONT_SMALL,
                        color: INK_SOFT,
                        overflow: 'hidden',
                        textOverflow: 'ellipsis',
                        whiteSpace: 'nowrap',
                      }}
                    >
                      {offer.desc}
                    </div>
                  </div>
                  <div style={{ textAlign: 'right', flexShrink: 0 }}>
                    <div
                      style={{
                        fontWeight: 'bold',
                        color: soldOut ? SEAL_RED : affordable ? INK : INK_FAINT,
                        whiteSpace: 'nowrap',
                      }}
                    >
                      {offer.cost}a
                    </div>
                    {offer.stock >= 0 && (
                      <div
                        style={{
                          fontSize: FONT_SMALL,
                          color: soldOut ? SEAL_RED : SEAL_AMBER,
                        }}
                      >
                        {soldOut
                          ? t(lang, 'Sold out', 'Распродано')
                          : t(lang, `${offer.stock} left`, `Ост.: ${offer.stock}`)}
                      </div>
                    )}
                  </div>
                </div>
              );
            })
          )}
        </div>

        {/* Right: Inspector / Preview Card */}
        <div style={detailPaneStyle}>
          {!selectedOffer ? (
            <div
              style={{
                margin: 'auto',
                color: INK_SOFT,
                fontStyle: 'italic',
                textAlign: 'center',
              }}
            >
              {t(
                lang,
                'Select an item from the ledger to inspect it.',
                'Выберите предмет из списка, чтобы осмотреть его.',
              )}
            </div>
          ) : (
            <>
              <div style={previewBoxStyle}>
                {selectedOffer.preview ? (
                  <img
                    src={selectedOffer.preview}
                    alt={selectedOffer.name}
                    style={{
                      width: '64px',
                      height: '64px',
                      imageRendering: 'pixelated',
                      objectFit: 'contain',
                    }}
                  />
                ) : (
                  <span style={{ color: INK_FAINT }}>
                    {t(lang, 'No preview', 'Нет превью')}
                  </span>
                )}
              </div>

              <div
                style={{
                  textAlign: 'center',
                  fontFamily: TITLE_FONT,
                  fontSize: '17px',
                  fontWeight: 'bold',
                  color: TITLE,
                  marginBottom: '6px',
                }}
              >
                {selectedOffer.name}
              </div>

              <div
                style={{
                  display: 'flex',
                  justifyContent: 'center',
                  gap: '6px',
                  flexWrap: 'wrap',
                  marginBottom: '10px',
                }}
              >
                <span style={badgeStyle(INK_SOFT)}>
                  {categoryLabel(selectedOffer.category, lang)}
                </span>
                {!!selectedOffer.is_custom && (
                  <span style={badgeStyle(INK_SOFT)}>
                    {t(lang, 'Custom Stock', 'Особая позиция')}
                  </span>
                )}
                {selectedOffer.stock === 0 && (
                  <span style={badgeStyle(SEAL_RED)}>
                    {t(lang, 'Out of Stock', 'Нет в наличии')}
                  </span>
                )}
                {selectedOffer.stock > 0 && (
                  <span style={badgeStyle(SEAL_AMBER)}>
                    {t(lang, `In Stock: ${selectedOffer.stock}`, `В наличии: ${selectedOffer.stock}`)}
                  </span>
                )}
              </div>

              <div style={rulerStyle} />

              {!!selectedOffer.desc && (
                <div style={{ marginBottom: '10px', fontWeight: 'bold', color: INK }}>
                  {selectedOffer.desc}
                </div>
              )}

              {!!selectedOffer.added_by && (
                <div style={{ fontSize: FONT_SMALL, color: SEAL_AMBER, marginBottom: '8px' }}>
                  {t(lang, 'Consigned by:', 'Выставлено:')} <b>{selectedOffer.added_by}</b>
                </div>
              )}

              {!!stripHtml(selectedOffer.item_desc) && (
                <div
                  style={{
                    fontSize: FONT_SMALL,
                    color: INK_SOFT,
                    fontStyle: 'italic',
                    whiteSpace: 'pre-line',
                    marginBottom: '12px',
                  }}
                >
                  {stripHtml(selectedOffer.item_desc)}
                </div>
              )}

              <div style={{ marginTop: 'auto', paddingTop: '10px' }}>
                <div
                  style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'baseline',
                    padding: '6px 0',
                    borderTop: `1px dashed ${PARCHMENT_SHADOW}`,
                    marginBottom: '8px',
                  }}
                >
                  <span style={{ color: INK_SOFT }}>
                    {t(lang, 'Contribution (cash):', 'Вклад (наличными):')}
                  </span>
                  <b style={{ fontSize: '16px', color: INK }}>
                    {selectedOffer.cost} {t(lang, 'amna', 'амнов')}
                  </b>
                </div>

                <button
                  type="button"
                  style={inkButtonStyle({
                    color: confirming ? SEAL_AMBER : SEAL_GREEN,
                    disabled: !canBuy(selectedOffer),
                  })}
                  disabled={!canBuy(selectedOffer)}
                  onClick={() => handlePurchase(selectedOffer)}
                >
                  {selectedOffer.stock === 0
                    ? t(lang, 'Out of Stock', 'Нет в наличии')
                    : cash < selectedOffer.cost
                      ? t(
                          lang,
                          `Hand over ${selectedOffer.cost - cash} more amna`,
                          `Нужно ещё ${selectedOffer.cost - cash} амнов`,
                        )
                      : confirming
                        ? t(
                            lang,
                            `Confirm Contribution (${selectedOffer.cost} amna)`,
                            `Подтвердить (${selectedOffer.cost} амнов)`,
                          )
                        : t(
                            lang,
                            `Acquire for ${selectedOffer.cost} amna`,
                            `Приобрести за ${selectedOffer.cost} амнов`,
                          )}
                </button>

                {confirming && (
                  <div
                    style={{
                      textAlign: 'center',
                      fontSize: FONT_SMALL,
                      color: SEAL_AMBER,
                      marginTop: '4px',
                    }}
                  >
                    {t(
                      lang,
                      `Click again to confirm spending ${selectedOffer.cost} amna in cash.`,
                      `Нажмите ещё раз для подтверждения вклада в ${selectedOffer.cost} амнов.`,
                    )}
                  </div>
                )}

                {canManage && !!selectedOffer.is_custom && (
                  <button
                    type="button"
                    style={{
                      ...inkButtonStyle({ color: SEAL_RED }),
                      marginTop: '6px',
                    }}
                    onClick={() => act('remove_custom_offer', { id: selectedOffer.id })}
                  >
                    {t(
                      lang,
                      'Withdraw from Sale (Return to Counter)',
                      'Снять с продажи (вернуть на стойку)',
                    )}
                  </button>
                )}
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  );
};

export const EliteShop = () => {
  const { act, data } = useBackend<EliteShopData>();
  const lang: UiLang = data.lang === 'ru' ? 'ru' : 'en';
  return (
    <Window width={860} height={680} theme="parchment">
      <Window.Content>
        <div style={pageStyle}>
          <EliteShopCatalog
            data={data}
            lang={lang}
            act={act}
            cashHint={t(
              lang,
              'Insert coins directly into the Treasury Armory Depot to pay. Your coins are held separately and returned automatically when you close this window.',
              'Внесите монеты напрямую в хранилище сокровищницы. Ваши монеты учитываются отдельно и автоматически вернутся при закрытии окна.',
            )}
          />
        </div>
      </Window.Content>
    </Window>
  );
};
