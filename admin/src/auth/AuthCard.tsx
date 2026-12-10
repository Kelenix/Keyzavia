import { Center, Image, Paper, Stack, Text, Title } from '@mantine/core';
import type { ReactNode } from 'react';
import logo from '../../../assets/branding/keyzavia-logo-horizontal.svg';
import { PAGE_BACKGROUND } from '../theme';

/** The frame of the sign-in pages: logo, title, then the form. */
export function AuthCard({ title, subtitle, children }: { title: string; subtitle?: string; children: ReactNode }) {
  return (
    <Center mih="100vh" bg={PAGE_BACKGROUND} p="md">
      <Paper withBorder shadow="sm" radius="lg" p="xl" w={420} maw="100%">
        <Stack gap="lg">
          <Image src={logo} alt="Keyzavia" h={40} w="auto" fit="contain" />
          <div>
            <Title order={2} size="h3">
              {title}
            </Title>
            {subtitle && (
              <Text c="dimmed" size="sm" mt={4}>
                {subtitle}
              </Text>
            )}
          </div>
          {children}
        </Stack>
      </Paper>
    </Center>
  );
}
