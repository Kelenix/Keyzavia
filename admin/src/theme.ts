import { createTheme, type MantineColorsTuple } from '@mantine/core';

/** Keyzavia brand kit (INTAKE §2): Electric Blue, Fresh Mint, Sunshine, Coral Pop, Deep Ink. */
const electric: MantineColorsTuple = [
  '#eff6ff', '#dbeafe', '#bfdbfe', '#93c5fd', '#60a5fa', '#3b82f6', '#2563eb', '#1d4ed8', '#1e40af', '#1e3a8a',
];
const mint: MantineColorsTuple = [
  '#e6fcf8', '#c3f7ee', '#8eefdf', '#55e4cc', '#22d6b8', '#00c9ad', '#00bfa6', '#00a18c', '#008272', '#006659',
];
const sunshine: MantineColorsTuple = [
  '#fffaeb', '#fff3cc', '#ffe9a3', '#ffdf7a', '#ffd166', '#f5c04a', '#e0a82e', '#b8861f', '#8f6714', '#664909',
];
const coral: MantineColorsTuple = [
  '#fff0f0', '#ffdddd', '#ffbcbc', '#ff9898', '#ff7f7f', '#ff6b6b', '#f25555', '#d63f3f', '#b12f2f', '#8a2222',
];

export const theme = createTheme({
  primaryColor: 'electric',
  primaryShade: 6,
  colors: { electric, mint, sunshine, coral },
  black: '#14243B',
  defaultRadius: 'md',
  fontFamily: 'Inter, system-ui, sans-serif',
  headings: { fontFamily: '"Plus Jakarta Sans", Inter, system-ui, sans-serif', fontWeight: '700' },
});

export const PAGE_BACKGROUND = '#F5F9FF';
