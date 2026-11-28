# Meu ERP CRM

Base de um ERP e CRM em português do Brasil. O Dashboard usa dados de exemplo. Os links dos módulos abrem páginas reservadas para as próximas etapas.

## Desenvolvimento local

Use Node.js 22 ou superior e execute:

```bash
npm install
cp .env.example .env.local
npm run dev
```

Preencha `.env.local` com a URL e a chave publicável do projeto Supabase. Projetos com chave legada podem usar `NEXT_PUBLIC_SUPABASE_ANON_KEY`. Para validar a compilação, execute `npm run build`. Use `npm start` para iniciar a compilação de produção.

## Configuração do Supabase

1. Em um projeto Supabase novo, execute `schema.sql` no SQL Editor.
2. Em **Authentication → URL Configuration**, defina **Site URL** como a URL base do aplicativo. Em desenvolvimento, use `http://localhost:3000`. Use a URL pública correta em produção.
3. Habilite o provedor de e-mail. Se **Confirm email** estiver habilitado, em **Authentication → Email Templates → Confirm signup**, use o link abaixo no modelo para concluir a confirmação na rota do aplicativo.

   ```html
   <a href="{{ .SiteURL }}/auth/confirmacao?token_hash={{ .TokenHash }}">Confirmar e-mail</a>
   ```

4. Cadastre a primeira conta e confirme o e-mail. No SQL Editor, promova a conta de confiança usando seu UUID de **Authentication → Users**.

   ```sql
   update public.profiles
   set cargo = 'admin'
   where id = '<UUID da conta>';
   ```

Novas contas recebem o cargo de vendedor. Administradores acessam todos os registros. Vendedores mantêm seus clientes e orçamentos, criam ordens próprias e podem editá-las até a atribuição de um técnico. Também consultam o catálogo ativo. Técnicos consultam as ordens atribuídas e os clientes associados. O financeiro fica restrito a administradores. Para atribuir o cargo de técnico, atualize `profiles.cargo` com uma conta administradora ou pelo SQL Editor.
