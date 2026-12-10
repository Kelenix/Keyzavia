import { AppShell, Badge, Burger, Group, Image, Menu, NavLink, Text, UnstyledButton } from '@mantine/core';
import { useDisclosure } from '@mantine/hooks';
import {
  IconBell,
  IconCategory,
  IconChevronDown,
  IconHistory,
  IconKey,
  IconLayoutDashboard,
  IconLogout,
  IconPalette,
  IconReceipt,
  IconSettings,
  IconSticker,
  IconTypography,
} from '@tabler/icons-react';
import { NavLink as RouterLink, Outlet, useLocation, useNavigate } from 'react-router';
import logo from '../../../assets/branding/keyzavia-logo-horizontal.svg';
import { useAdmin, useAuth } from '../auth/AuthProvider';
import { PAGE_BACKGROUND } from '../theme';

const LINKS = [
  { to: '/', label: 'Tableau de bord', icon: IconLayoutDashboard },
  { to: '/themes', label: 'Thèmes', icon: IconPalette },
  { to: '/categories', label: 'Catégories', icon: IconCategory },
  { to: '/fonts', label: 'Polices', icon: IconTypography },
  { to: '/stickers', label: 'Stickers', icon: IconSticker },
  { to: '/notifications', label: 'Notifications', icon: IconBell },
  { to: '/purchases', label: 'Achats et abonnements', icon: IconReceipt },
  { to: '/settings', label: 'Configuration', icon: IconSettings },
  { to: '/audit', label: 'Journal d’audit', icon: IconHistory },
];

export function Shell() {
  const [opened, { toggle, close }] = useDisclosure();
  const admin = useAdmin();
  const { signOut } = useAuth();
  const { pathname } = useLocation();
  const navigate = useNavigate();
  const active = (to: string) => (to === '/' ? pathname === '/' : pathname.startsWith(to));

  return (
    <AppShell header={{ height: 60 }} navbar={{ width: 250, breakpoint: 'sm', collapsed: { mobile: !opened } }} padding="lg">
      <AppShell.Header>
        <Group h="100%" px="md" justify="space-between">
          <Group gap="sm">
            <Burger opened={opened} onClick={toggle} hiddenFrom="sm" size="sm" aria-label="Menu" />
            <Image src={logo} alt="Keyzavia" h={30} w="auto" fit="contain" />
            <Badge variant="light" visibleFrom="xs">
              Back-office
            </Badge>
          </Group>
          <Menu position="bottom-end" withinPortal>
            <Menu.Target>
              <UnstyledButton aria-label="Compte">
                <Group gap={6}>
                  <div style={{ textAlign: 'right' }}>
                    <Text size="sm" fw={600}>
                      {admin.displayName}
                    </Text>
                    <Text size="xs" c="dimmed">
                      {admin.role === 'super_admin' ? 'Super administrateur' : 'Administrateur'}
                    </Text>
                  </div>
                  <IconChevronDown size={16} />
                </Group>
              </UnstyledButton>
            </Menu.Target>
            <Menu.Dropdown>
              <Menu.Label>{admin.email}</Menu.Label>
              <Menu.Item leftSection={<IconKey size={16} />} onClick={() => navigate('/reset-password')}>
                Changer le mot de passe
              </Menu.Item>
              <Menu.Item color="red" leftSection={<IconLogout size={16} />} onClick={() => signOut()}>
                Se déconnecter
              </Menu.Item>
            </Menu.Dropdown>
          </Menu>
        </Group>
      </AppShell.Header>
      <AppShell.Navbar p="sm">
        {LINKS.map(({ to, label, icon: Icon }) => (
          <NavLink
            key={to}
            component={RouterLink}
            to={to}
            label={label}
            leftSection={<Icon size={18} stroke={1.6} />}
            active={active(to)}
            onClick={close}
            style={{ borderRadius: 8 }}
          />
        ))}
      </AppShell.Navbar>
      <AppShell.Main bg={PAGE_BACKGROUND}>
        <Outlet />
      </AppShell.Main>
    </AppShell>
  );
}
