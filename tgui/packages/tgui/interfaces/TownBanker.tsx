import type { CSSProperties, ReactNode } from 'react';
import { useEffect, useState } from 'react';
import { RestrictedInput } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  EliteShopCatalog,
  type EliteShopData,
  type EliteShopStaticData,
} from './EliteShop';

type BankerTab = 'account' | 'insurance' | 'armory';
type UiLang = 'en' | 'ru';

type ItemStatus = 'insurable' | 'insured' | 'insured_other' | 'refused';
type PolicyPlace = 'carried' | 'vault' | 'elsewhere';

type InsuranceItemRow = {
  ref: string;
  name: string;
  value: number;
  premium: number;
  status: ItemStatus;
  note: string | null;
};

type InsurancePolicyRow = {
  name: string;
  value: number;
  place: PolicyPlace;
};

type InsuranceClaim = {
  tier: number;
  ready: BooleanLike;
  seconds_left: number;
};

type InsuranceTier = {
  tier: number;
  name: string;
  wait_seconds: number;
  fee: number;
  available: BooleanLike;
};

type InsuranceData = {
  rate: number;
  rate_min: number;
  rate_max: number;
  min_premium: number;
  min_premium_arms: number;
  can_set_rate: BooleanLike;
  items: InsuranceItemRow[];
  insure_all_cost: number;
  policies: InsurancePolicyRow[];
  vault_count: number;
  vault_value: number;
  claims_filed: number;
  claim: InsuranceClaim | null;
  tiers: InsuranceTier[];
};

type BankerPersona = {
  id: string;
  name: string;
  title: string;
  mood: string;
  line: string;
  portrait_url?: string | null;
  fallback_sprite?: string | null;
};

type TownBankerData = {
  lang?: UiLang;
  customer_name: string;
  is_noble: BooleanLike;
  has_account: BooleanLike;
  balance: number | null;
  cash_on_counter: number;
  tax_rate_pct: number;
  banker?: BankerPersona;
  active_tab: BankerTab;
  insurance: InsuranceData | null;
  elite_shop: EliteShopData | null;
  elite_shop_static?: EliteShopStaticData;
};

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

const DENOMINATIONS = [
  { id: 'ROLDON', label: 'Roldon (1000a)', value: 1000 },
  { id: 'DANTER', label: 'Danter (100a)', value: 100 },
  { id: 'CENTAUR', label: 'Centaur (50a)', value: 50 },
  { id: 'TARAN', label: 'Taran (10a)', value: 10 },
  { id: 'FANDAR', label: 'Fandar (1a)', value: 1 },
];

const t = (lang: UiLang, en: string, ru: string) => (lang === 'ru' ? ru : en);

const pageStyle: CSSProperties = {
  display: 'flex',
  flexDirection: 'column',
  height: '100%',
  padding: '12px 22px 14px 22px',
  fontFamily: SERIF,
  color: INK,
  fontSize: FONT_BODY,
  lineHeight: 1.45,
  boxSizing: 'border-box',
};

const titleStyle: CSSProperties = {
  textAlign: 'center',
  fontSize: '20px',
  fontWeight: 'bold',
  fontFamily: TITLE_FONT,
  color: TITLE,
  margin: '0 0 2px 0',
};

const rulerStyle: CSSProperties = {
  height: '1px',
  background: `linear-gradient(90deg, transparent 0%, ${INK_FAINT} 18%, ${INK_FAINT} 82%, transparent 100%)`,
  border: 'none',
  margin: '5px 0 8px 0',
  flexShrink: 0,
};

const portraitBannerStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  gap: '14px',
  background: CARD_BG,
  border: `1px solid ${INK_SOFT}`,
  borderRadius: '3px',
  padding: '8px 14px',
  marginBottom: '8px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
  flexShrink: 0,
};

const portraitFrameStyle = (mood: string): CSSProperties => {
  const borderCol =
    mood === 'happy'
      ? SEAL_GREEN
      : mood === 'annoyed'
        ? SEAL_RED
        : mood === 'drinking'
          ? SEAL_AMBER
          : INK_SOFT;
  return {
    width: '112px',
    height: '112px',
    flexShrink: 0,
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'center',
    background: 'rgba(0, 0, 0, 0.12)',
    border: `2px solid ${borderCol}`,
    borderRadius: '3px',
    overflow: 'hidden',
    boxShadow: `inset 0 0 8px ${CARD_SHADOW}`,
  };
};

const summaryBarStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  justifyContent: 'space-between',
  flexWrap: 'wrap',
  gap: '10px',
  background: CARD_BG,
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  padding: '6px 14px',
  marginBottom: '8px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
  flexShrink: 0,
};

const mainTabBarStyle: CSSProperties = {
  display: 'flex',
  gap: '6px',
  marginBottom: '8px',
  borderBottom: `1px solid ${INK_FAINT}`,
  paddingBottom: '7px',
  flexShrink: 0,
};

const mainTabStyle = (active: boolean): CSSProperties => ({
  fontFamily: TITLE_FONT,
  fontSize: FONT_LEAD,
  fontWeight: 'bold',
  padding: '4px 15px',
  color: active ? TITLE : INK_SOFT,
  background: active ? TAB_ACTIVE_BG : 'transparent',
  border: `1px solid ${active ? INK_SOFT : INK_FAINT}`,
  borderRadius: '2px',
  cursor: 'pointer',
});

const cardStyle: CSSProperties = {
  background: CARD_BG,
  border: `1px solid ${INK_FAINT}`,
  borderRadius: '2px',
  padding: '12px 16px',
  marginBottom: '12px',
  boxShadow: `1px 1px 4px ${CARD_SHADOW}`,
};

const headingStyle: CSSProperties = {
  fontFamily: TITLE_FONT,
  color: TITLE,
  fontSize: '16px',
  fontWeight: 'bold',
  margin: '0 0 8px 0',
  borderBottom: `1px solid ${INK_FAINT}`,
  paddingBottom: '3px',
};

const rowStyle: CSSProperties = {
  display: 'flex',
  alignItems: 'center',
  gap: '8px',
  padding: '5px 0',
  borderBottom: `1px dashed ${PARCHMENT_SHADOW}`,
};

const inkButtonStyle = (opts: { color?: string; disabled?: boolean } = {}): CSSProperties => {
  const col = opts.color || INK;
  return {
    fontFamily: SERIF,
    fontSize: FONT_BODY,
    fontWeight: 'bold',
    padding: '4px 12px',
    color: col,
    background: opts.disabled ? 'transparent' : BUTTON_BG,
    border: opts.disabled ? `1px dashed ${INK_FAINT}` : `1px solid ${col}`,
    borderRadius: '2px',
    cursor: opts.disabled ? 'default' : 'pointer',
    opacity: opts.disabled ? 0.6 : 1,
    whiteSpace: 'nowrap',
  };
};

const InkButton = (props: {
  children: ReactNode;
  disabled?: boolean;
  color?: string;
  onClick: () => void;
}) => (
  <button
    type="button"
    style={inkButtonStyle({ color: props.color, disabled: props.disabled })}
    disabled={props.disabled}
    onClick={props.onClick}
  >
    {props.children}
  </button>
);

const formatTime = (seconds: number) => {
  const mins = Math.floor(seconds / 60);
  const secs = seconds % 60;
  return `${mins}m ${String(secs).padStart(2, '0')}s`;
};

const formatWait = (seconds: number, lang: UiLang) =>
  seconds <= 0
    ? t(lang, 'immediately', 'сразу')
    : `${Math.round(seconds / 60)} ${t(lang, 'min', 'мин')}`;

const BankerBanner = (props: { banker?: BankerPersona }) => {
  const { banker } = props;
  if (!banker) return null;

  const imgSrc = banker.portrait_url || banker.fallback_sprite;
  const isFallback = !banker.portrait_url;

  return (
    <div style={portraitBannerStyle}>
      <div style={portraitFrameStyle(banker.mood)}>
        {imgSrc ? (
          <img
            src={imgSrc}
            alt={banker.name}
            style={{
              width: isFallback ? '96px' : '100%',
              height: isFallback ? '96px' : '100%',
              objectFit: isFallback ? 'contain' : 'cover',
              imageRendering: 'pixelated',
            }}
          />
        ) : (
          <span style={{ color: INK_FAINT, fontSize: FONT_SMALL }}>?</span>
        )}
      </div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ display: 'flex', alignItems: 'baseline', gap: '8px', flexWrap: 'wrap' }}>
          <b style={{ fontFamily: TITLE_FONT, fontSize: '16px', color: TITLE }}>
            {banker.name}
          </b>
          {!!banker.title && (
            <span style={{ fontSize: FONT_SMALL, color: INK_SOFT }}>
              — {banker.title}
            </span>
          )}
        </div>
        {!!banker.line && (
          <div
            style={{
              marginTop: '4px',
              fontStyle: 'italic',
              color: INK,
              fontSize: FONT_BODY,
            }}
          >
            &laquo;{banker.line}&raquo;
          </div>
        )}
      </div>
    </div>
  );
};

const AccountTab = (props: {
  data: TownBankerData;
  lang: UiLang;
  act: (action: string, params?: Record<string, unknown>) => void;
}) => {
  const { data, lang, act } = props;
  const [withdrawDenom, setWithdrawDenom] = useState<string>('DANTER');
  const [withdrawCount, setWithdrawCount] = useState<number>(1);
  const [customWithdraw, setCustomWithdraw] = useState<number>(50);
  const [customDeposit, setCustomDeposit] = useState<number>(1);

  useEffect(() => {
    if (data.cash_on_counter > 0) {
      setCustomDeposit((prev) => Math.min(Math.max(1, prev), data.cash_on_counter));
    } else {
      setCustomDeposit(1);
    }
  }, [data.cash_on_counter]);

  const hasAccount = !!data.has_account && data.balance !== null;
  const balance = hasAccount ? (data.balance as number) : 0;
  const denomObj = DENOMINATIONS.find((d) => d.id === withdrawDenom) || DENOMINATIONS[1];
  const maxDenomCount = Math.max(0, Math.floor(balance / denomObj.value));

  return (
    <div style={{ overflowY: 'auto', flex: 1, paddingRight: '4px' }}>
      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Personal Ledger', 'Личный счёт')} — {data.customer_name}
        </div>
        {!hasAccount ? (
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '12px' }}>
            <span style={{ color: INK_SOFT }}>
              {t(
                lang,
                'You do not yet hold a Waterdeep Guild Bank account.',
                'У вас ещё нет счёта в банке Гильдии Глубоководья.',
              )}
            </span>
            <InkButton color={SEAL_GREEN} onClick={() => act('open_account')}>
              {t(lang, 'Open Bank Account', 'Открыть счёт')}
            </InkButton>
          </div>
        ) : (
          <>
            <div style={rowStyle}>
              <span style={{ flex: 1, color: INK_SOFT }}>
                {t(lang, 'Account Balance', 'Баланс счёта')}
              </span>
              <b style={{ color: SEAL_GREEN, fontSize: FONT_LEAD }}>
                {balance} {t(lang, 'amna', 'амнов')}
              </b>
            </div>
            <div style={rowStyle}>
              <span style={{ flex: 1, color: INK_SOFT }}>
                {t(lang, 'Deposit Tax Rate', 'Налог на вклад')}
              </span>
              <b>
                {data.is_noble
                  ? t(lang, 'Exempt (Noble Privilege)', 'Освобождён (привилегия знати)')
                  : `${data.tax_rate_pct}%`}
              </b>
            </div>
          </>
        )}
      </div>

      <div style={cardStyle}>
        <div style={headingStyle}>{t(lang, 'Coins on the Counter', 'Монеты на стойке')}</div>
        <div style={rowStyle}>
          <span style={{ flex: 1, color: INK_SOFT }}>
            {t(
              lang,
              'Hand coins directly to the Banker to place them on the counter. You may deposit them into your account, spend them in the Treasury Armory, or take them back.',
              'Передайте монеты банкиру в руки — они появятся на стойке. Их можно положить на счёт, потратить в сокровищнице казны или забрать обратно.',
            )}
          </span>
          <b style={{ fontSize: FONT_LEAD, color: data.cash_on_counter > 0 ? SEAL_GREEN : INK_SOFT }}>
            {data.cash_on_counter} {t(lang, 'amna', 'амнов')}
          </b>
        </div>
        <div
          style={{
            display: 'flex',
            flexWrap: 'wrap',
            alignItems: 'center',
            gap: '8px',
            marginTop: '10px',
            justifyContent: 'flex-end',
          }}
        >
          {hasAccount && data.cash_on_counter > 0 && (
            <>
              <span style={{ color: INK_SOFT, fontSize: FONT_SMALL }}>
                {t(lang, 'Amount:', 'Сумма:')}
              </span>
              <RestrictedInput
                minValue={1}
                maxValue={Math.max(1, data.cash_on_counter)}
                value={customDeposit}
                onChange={(val) => setCustomDeposit(val)}
                width="75px"
              />
              <InkButton
                color={SEAL_GREEN}
                disabled={customDeposit < 1 || customDeposit > data.cash_on_counter}
                onClick={() => act('deposit_cash', { amount: customDeposit })}
              >
                {t(lang, 'Deposit', 'Внести')} ({customDeposit}a)
              </InkButton>
            </>
          )}
          <InkButton
            color={SEAL_GREEN}
            disabled={!hasAccount || data.cash_on_counter <= 0}
            onClick={() => act('deposit_cash', { amount: data.cash_on_counter })}
          >
            {t(lang, 'Deposit All', 'Внести всё')} ({data.cash_on_counter}a)
          </InkButton>
          <InkButton disabled={data.cash_on_counter <= 0} onClick={() => act('return_cash')}>
            {t(lang, 'Return Coins', 'Забрать монеты')}
          </InkButton>
        </div>
      </div>

      {hasAccount && (
        <div style={cardStyle}>
          <div style={headingStyle}>
            {t(lang, 'Withdraw Coins from Account', 'Снять монеты со счёта')}
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', marginBottom: '10px' }}>
            {DENOMINATIONS.map((d) => (
              <button
                key={d.id}
                type="button"
                style={{
                  ...inkButtonStyle({
                    color: withdrawDenom === d.id ? TITLE : INK_SOFT,
                  }),
                  background: withdrawDenom === d.id ? TAB_ACTIVE_BG : 'transparent',
                }}
                onClick={() => {
                  setWithdrawDenom(d.id);
                  setWithdrawCount(1);
                }}
              >
                {d.label}
              </button>
            ))}
          </div>
          <div style={rowStyle}>
            <span style={{ flex: 1 }}>
              {t(lang, 'Number of', 'Количество монет')} <b>{denomObj.label}</b> ({t(lang, 'max', 'макс.')} {maxDenomCount}):
            </span>
            <RestrictedInput
              minValue={1}
              maxValue={Math.max(1, maxDenomCount)}
              value={withdrawCount}
              onChange={(val) => setWithdrawCount(val)}
              width="70px"
            />
            <InkButton
              disabled={maxDenomCount < 1 || withdrawCount < 1 || withdrawCount > maxDenomCount}
              onClick={() =>
                act('withdraw_cash', {
                  denomination: denomObj.id,
                  amount: withdrawCount,
                })
              }
            >
              {t(lang, 'Withdraw', 'Снять')} ({withdrawCount * denomObj.value}a)
            </InkButton>
          </div>
          <div style={{ ...rowStyle, borderBottom: 'none', paddingTop: '8px' }}>
            <span style={{ flex: 1, color: INK_SOFT }}>
              {t(lang, 'Or withdraw exact amount (mixed coins):', 'Или снять точную сумму (разными монетами):')}
            </span>
            <RestrictedInput
              minValue={1}
              maxValue={Math.max(1, balance)}
              value={customWithdraw}
              onChange={(val) => setCustomWithdraw(val)}
              width="85px"
            />
            <InkButton
              disabled={balance <= 0 || customWithdraw < 1 || customWithdraw > balance}
              onClick={() => act('withdraw_cash', { amount: customWithdraw })}
            >
              {t(lang, 'Withdraw', 'Снять')} {customWithdraw}a
            </InkButton>
          </div>
        </div>
      )}
    </div>
  );
};

const InsuranceTab = (props: {
  data: TownBankerData;
  insurance: InsuranceData;
  lang: UiLang;
  act: (action: string, params?: Record<string, unknown>) => void;
}) => {
  const { data, lang, act } = props;
  const ins = props.insurance;
  const [rateInput, setRateInput] = useState(ins.rate);

  useEffect(() => {
    setRateInput(ins.rate);
  }, [ins.rate]);

  const openTiers = ins.claim
    ? ins.tiers.filter((tier) => tier.tier > ins.claim!.tier)
    : ins.tiers;

  const placeLabel = (place: PolicyPlace) => {
    if (place === 'carried') return t(lang, 'Carried', 'При себе');
    if (place === 'vault') return t(lang, 'In the vault', 'В хранилище');
    return t(lang, 'Elsewhere', 'Где-то ещё');
  };

  return (
    <div style={{ overflowY: 'auto', flex: 1, paddingRight: '4px' }}>
      <div style={cardStyle}>
        <div style={headingStyle}>{t(lang, 'Rune Insurance Terms', 'Условия рунной страховки')}</div>
        <div style={rowStyle}>
          <span style={{ flex: 1, color: INK_SOFT }}>
            {t(lang, 'Premium Rate', 'Страховая ставка')}
          </span>
          {ins.can_set_rate ? (
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: '6px' }}>
              <RestrictedInput
                minValue={ins.rate_min}
                maxValue={ins.rate_max}
                value={rateInput}
                onChange={(val) => setRateInput(val)}
                width="60px"
              />
              <span>%</span>
              <InkButton onClick={() => act('set_rate', { rate: rateInput })}>
                {t(lang, 'Set', 'Задать')}
              </InkButton>
            </span>
          ) : (
            <b>{ins.rate}%</b>
          )}
        </div>
        <div style={{ fontSize: FONT_SMALL, color: INK_SOFT, fontStyle: 'italic', marginTop: '4px' }}>
          {t(
            lang,
            `Minimum premium ${ins.min_premium} amna (${ins.min_premium_arms} amna for arms & armor). Deducted from your bank account.`,
            `Минимальный взнос ${ins.min_premium} амнов (${ins.min_premium_arms} амнов для оружия и брони). Списывается с банковского счёта.`,
          )}
        </div>
      </div>

      <div style={cardStyle}>
        <div style={headingStyle}>{t(lang, 'Carried Belongings', 'Вещи при себе')}</div>
        {ins.items.length === 0 ? (
          <div style={{ color: INK_SOFT, fontStyle: 'italic' }}>
            {t(lang, 'You carry nothing the Guild can insure.', 'У вас нет вещей, подходящих для страховки.')}
          </div>
        ) : (
          <>
            {ins.items.map((item) => (
              <div key={item.ref} style={rowStyle}>
                <span style={{ flex: 1 }}>{item.name}</span>
                <span style={{ color: INK_SOFT, whiteSpace: 'nowrap' }}>
                  {item.status === 'refused' ? '—' : `${item.premium}a`}
                </span>
                {item.status === 'insured' && (
                  <span style={{ color: SEAL_GREEN, fontWeight: 'bold' }}>
                    {t(lang, 'Insured', 'Застраховано')}
                  </span>
                )}
                {item.status === 'refused' && (
                  <span style={{ color: INK_SOFT, fontStyle: 'italic', fontSize: FONT_SMALL }}>
                    {item.note || t(lang, 'Refused', 'Отказ')}
                  </span>
                )}
                {(item.status === 'insurable' || item.status === 'insured_other') && (
                  <InkButton onClick={() => act('insure', { ref: item.ref })}>
                    {item.status === 'insured_other'
                      ? t(lang, 'Re-insure', 'Перестраховать')
                      : t(lang, 'Insure', 'Застраховать')}{' '}
                    ({item.premium}a)
                  </InkButton>
                )}
              </div>
            ))}
            <div style={{ marginTop: '8px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '10px', flexWrap: 'wrap' }}>
              {ins.insure_all_cost > 0 &&
                (!data.has_account || (data.balance ?? 0) < ins.insure_all_cost) && (
                  <span style={{ fontSize: FONT_SMALL, color: SEAL_AMBER, fontStyle: 'italic' }}>
                    {!data.has_account
                      ? t(
                          lang,
                          'Open a bank account to pay insurance premiums.',
                          'Откройте банковский счёт для оплаты страховых взносов.',
                        )
                      : t(
                          lang,
                          `Account balance (${data.balance ?? 0}a) is below full cost — only items you can afford will be insured.`,
                          `На счёте (${data.balance ?? 0}a) не хватает на всё — застрахуется лишь часть вещей в пределах баланса.`,
                        )}
                  </span>
                )}
              <div style={{ marginLeft: 'auto' }}>
                <InkButton
                  color={SEAL_GREEN}
                  disabled={ins.insure_all_cost <= 0 || !data.has_account}
                  onClick={() => act('insure_all')}
                >
                  {t(lang, 'Insure All', 'Застраховать всё')} ({ins.insure_all_cost}a)
                </InkButton>
              </div>
            </div>
          </>
        )}
      </div>

      <div style={cardStyle}>
        <div style={headingStyle}>
          {t(lang, 'Active Policies & Vault Claim', 'Полисы и выдача из хранилища')}
        </div>
        {ins.policies.length === 0 ? (
          <div style={{ color: INK_SOFT, fontStyle: 'italic', marginBottom: '8px' }}>
            {t(lang, 'You hold no active policies.', 'У вас нет активных полисов.')}
          </div>
        ) : (
          ins.policies.map((policy, idx) => (
            <div key={idx} style={rowStyle}>
              <span style={{ flex: 1 }}>{policy.name}</span>
              <span style={{ color: INK_SOFT }}>{policy.value}a</span>
              <span style={{ minWidth: '85px', textAlign: 'right' }}>
                {placeLabel(policy.place)}
              </span>
            </div>
          ))
        )}

        <div style={{ ...rowStyle, marginTop: '8px' }}>
          <span style={{ flex: 1 }}>{t(lang, 'In the Vault', 'В хранилище')}</span>
          <b>
            {ins.vault_count} {t(lang, ins.vault_count === 1 ? 'item' : 'items', 'шт.')} ({ins.vault_value}a)
          </b>
        </div>

        {ins.claim && !!ins.claim.ready && (
          <div style={rowStyle}>
            <span style={{ flex: 1, color: SEAL_GREEN, fontWeight: 'bold' }}>
              {t(lang, 'Your claim is ready to collect.', 'Ваши вещи готовы к выдаче.')}
            </span>
            <InkButton color={SEAL_GREEN} onClick={() => act('collect')}>
              {t(lang, 'Collect', 'Забрать')}
            </InkButton>
          </div>
        )}

        {ins.claim && !ins.claim.ready && (
          <div style={rowStyle}>
            <span style={{ flex: 1 }}>{t(lang, 'Claim ready in', 'Выдача через')}</span>
            <b>{formatTime(ins.claim.seconds_left)}</b>
          </div>
        )}

        {!ins.claim?.ready &&
          openTiers.map((tier) => (
            <div key={tier.tier} style={rowStyle}>
              <span style={{ flex: 1 }}>
                {tier.name}: {formatWait(tier.wait_seconds, lang)}
              </span>
              <span style={{ color: INK_SOFT }}>
                {tier.fee <= 0 ? t(lang, 'Free', 'Бесплатно') : `${tier.fee}a`}
              </span>
              <InkButton
                disabled={!tier.available}
                onClick={() => act('claim', { tier: tier.tier })}
              >
                {ins.claim ? t(lang, 'Speed Up', 'Ускорить') : t(lang, 'File Claim', 'Запросить')}
              </InkButton>
            </div>
          ))}
      </div>
    </div>
  );
};

export const TownBanker = () => {
  const { act, data } = useBackend<TownBankerData>();
  const activeTab = data.active_tab;
  const setActiveTab = (tab: BankerTab) => {
    if (tab !== activeTab) act('select_tab', { tab });
  };
  const lang: UiLang = data.lang === 'ru' ? 'ru' : 'en';

  const hasAccount = !!data.has_account && data.balance !== null;

  return (
    <Window width={900} height={760} theme="parchment">
      <Window.Content>
        <div style={pageStyle}>
          <div style={titleStyle}>
            {t(lang, 'WATERDEEP GUILD BANK', 'БАНК ГИЛЬДИИ ГЛУБОКОВОДЬЯ')}
          </div>
          <div style={rulerStyle} />

          {/* Banker Talking Portrait & Live Speech Bubble */}
          <BankerBanner banker={data.banker} />

          {/* Top Persistent Ledger Strip */}
          <div style={summaryBarStyle}>
            <div>
              <span style={{ color: INK_SOFT }}>{t(lang, 'Account:', 'Счёт:')} </span>
              {hasAccount ? (
                <b style={{ color: SEAL_GREEN }}>
                  {data.balance} {t(lang, 'amna', 'амнов')}
                </b>
              ) : (
                <b style={{ color: SEAL_RED }}>{t(lang, 'None', 'Нет')}</b>
              )}
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
              <span>
                <span style={{ color: INK_SOFT }}>
                  {t(lang, 'Cash on Counter:', 'На стойке:')}{' '}
                </span>
                <b style={{ color: data.cash_on_counter > 0 ? SEAL_GREEN : INK_SOFT }}>
                  {data.cash_on_counter} {t(lang, 'amna', 'амнов')}
                </b>
              </span>
              {data.cash_on_counter > 0 && (
                <InkButton onClick={() => act('return_cash')}>
                  {t(lang, 'Return Coins', 'Забрать')}
                </InkButton>
              )}
            </div>
          </div>

          {/* 3 Service Tabs */}
          <div style={mainTabBarStyle}>
            <button
              type="button"
              style={mainTabStyle(activeTab === 'account')}
              onClick={() => setActiveTab('account')}
            >
              {t(lang, 'Bank Account', 'Банковский счёт')}
            </button>
            <button
              type="button"
              style={mainTabStyle(activeTab === 'insurance')}
              onClick={() => setActiveTab('insurance')}
            >
              {t(lang, 'Rune Insurance', 'Рунная страховка')}
            </button>
            <button
              type="button"
              style={mainTabStyle(activeTab === 'armory')}
              onClick={() => setActiveTab('armory')}
            >
              {t(lang, 'Treasury Armory', 'Сокровищница казны')}
            </button>
          </div>

          {activeTab === 'account' && <AccountTab data={data} lang={lang} act={act} />}
          {activeTab === 'insurance' && data.insurance && (
            <InsuranceTab data={data} insurance={data.insurance} lang={lang} act={act} />
          )}
          {activeTab === 'armory' && data.elite_shop && data.elite_shop_static && (
            <EliteShopCatalog
              data={data.elite_shop}
              staticData={data.elite_shop_static}
              lang={lang}
              act={act}
              hideHeader
              cashHint={t(
                lang,
                'Treasury Armory purchases use hard coins handed directly to the Banker — 100% goes straight into the City Treasury. Unspent coins return onto the counter when you leave.',
                'Покупки в сокровищнице оплачиваются наличными монетами из рук — 100% сразу поступает в казну града. Сдача автоматически вернётся на стойку при закрытии окна.',
              )}
            />
          )}
        </div>
      </Window.Content>
    </Window>
  );
};
