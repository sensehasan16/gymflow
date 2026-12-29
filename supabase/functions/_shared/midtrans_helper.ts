import { createClient, SupabaseClient } from 'jsr:@supabase/supabase-js@2';

export const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
};

export function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

export function createServiceClient(): SupabaseClient {
  const url = Deno.env.get('SUPABASE_URL') ?? '';
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  return createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

export async function requireAdmin(
  req: Request,
  serviceClient: SupabaseClient,
): Promise<{ adminId: string; authUserId: string } | Response> {
  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return jsonResponse({ error: 'Token otorisasi tidak ditemukan' }, 401);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const {
    data: { user },
    error: authError,
  } = await userClient.auth.getUser();

  if (authError || !user) {
    return jsonResponse({ error: 'Sesi admin tidak valid' }, 401);
  }

  const { data: userAdminRow, error: userAdminErr } = await userClient
    .from('admins')
    .select('id')
    .eq('auth_user_id', user.id)
    .maybeSingle();

  if (userAdminRow) {
    return { adminId: userAdminRow.id as string, authUserId: user.id };
  }

  const { data: serviceAdminRow, error: serviceAdminErr } = await serviceClient
    .from('admins')
    .select('id')
    .eq('auth_user_id', user.id)
    .maybeSingle();

  if (serviceAdminRow) {
    return { adminId: serviceAdminRow.id as string, authUserId: user.id };
  }

  if (userAdminErr || serviceAdminErr) {
    return jsonResponse(
      {
        error: `Gagal memverifikasi admin: ${serviceAdminErr?.message ?? userAdminErr?.message}`,
      },
      500,
    );
  }

  return jsonResponse({ error: 'Pengguna bukan admin terdaftar' }, 403);
}

export async function sha512Hex(input: string): Promise<string> {
  const data = new TextEncoder().encode(input);
  const hashBuffer = await crypto.subtle.digest('SHA-512', data);
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export function mapMidtransStatus(
  transactionStatus: string,
  fraudStatus?: string,
): 'paid' | 'pending' | 'rejected' | 'cancelled' {
  if (transactionStatus === 'settlement') {
    return 'paid';
  }
  if (transactionStatus === 'capture') {
    return fraudStatus === 'accept' ? 'paid' : 'pending';
  }
  if (transactionStatus === 'pending') {
    return 'pending';
  }
  if (transactionStatus === 'deny') {
    return 'rejected';
  }
  if (
    transactionStatus === 'expire' ||
    transactionStatus === 'cancel' ||
    transactionStatus === 'failure'
  ) {
    return 'cancelled';
  }
  return 'pending';
}

function getTodayWibDateString(): string {
  const nowWib = new Date(Date.now() + 7 * 60 * 60 * 1000);
  return nowWib.toISOString().slice(0, 10);
}

function addDaysToDateString(dateStr: string, days: number): string {
  const date = new Date(`${dateStr}T00:00:00Z`);
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}

export async function applyMidtransPaymentResult(
  serviceClient: SupabaseClient,
  params: {
    paymentId: string;
    membershipId: string;
    memberId: string;
    durationDays: number;
    currentStatus: string;
    nextStatus: 'paid' | 'pending' | 'rejected' | 'cancelled';
    transactionId?: string;
    paymentType?: string;
  },
): Promise<{ status: string; updated: boolean }> {
  // Idempoten: jangan ubah jika status sudah final (paid/rejected/cancelled)
  if (params.currentStatus !== 'pending') {
    return { status: params.currentStatus, updated: false };
  }

  if (params.nextStatus === 'pending') {
    await serviceClient
      .from('payments')
      .update({
        midtrans_transaction_id: params.transactionId ?? null,
        payment_type: params.paymentType ?? null,
      })
      .eq('id', params.paymentId)
      .eq('status', 'pending');
    return { status: 'pending', updated: false };
  }

  if (params.nextStatus === 'paid') {
    const todayWib = getTodayWibDateString();

    const { data: activeMemberships } = await serviceClient
      .from('memberships')
      .select('end_date')
      .eq('member_id', params.memberId)
      .eq('status', 'active')
      .gte('end_date', todayWib)
      .neq('id', params.membershipId)
      .order('end_date', { ascending: false })
      .limit(1);

    let startDate = todayWib;
    if (activeMemberships && activeMemberships.length > 0) {
      const latestEnd = activeMemberships[0].end_date as string | null;
      if (latestEnd) {
        startDate = addDaysToDateString(latestEnd, 1);
      }
    }
    const endDate = addDaysToDateString(startDate, params.durationDays - 1);

    await serviceClient
      .from('payments')
      .update({
        status: 'paid',
        midtrans_transaction_id: params.transactionId ?? null,
        payment_type: params.paymentType ?? null,
        verified_at: new Date().toISOString(),
      })
      .eq('id', params.paymentId)
      .eq('status', 'pending');

    await serviceClient
      .from('memberships')
      .update({
        status: 'active',
        start_date: startDate,
        end_date: endDate,
      })
      .eq('id', params.membershipId);

    return { status: 'paid', updated: true };
  }

  // rejected atau cancelled -> membership ikut cancelled
  await serviceClient
    .from('payments')
    .update({
      status: params.nextStatus,
      midtrans_transaction_id: params.transactionId ?? null,
      payment_type: params.paymentType ?? null,
      reject_reason:
        params.nextStatus === 'rejected'
          ? 'Pembayaran ditolak oleh Midtrans'
          : null,
      verified_at: new Date().toISOString(),
    })
    .eq('id', params.paymentId)
    .eq('status', 'pending');

  await serviceClient
    .from('memberships')
    .update({ status: 'cancelled' })
    .eq('id', params.membershipId);

  return { status: params.nextStatus, updated: true };
}

export async function applyMidtransBookingResult(
  serviceClient: SupabaseClient,
  params: {
    bookingId: string;
    currentBookingStatus: string;
    currentPaymentStatus: string;
    nextStatus: 'paid' | 'pending' | 'rejected' | 'cancelled';
    transactionId?: string;
    paymentType?: string;
  },
): Promise<{ status: string; updated: boolean }> {
  // Idempoten: jangan ubah jika booking sudah Lunas atau sudah batal/ditolak
  if (params.currentPaymentStatus === 'paid') {
    return { status: 'paid', updated: false };
  }
  if (
    params.currentBookingStatus === 'cancelled' ||
    params.currentBookingStatus === 'rejected'
  ) {
    return { status: params.currentBookingStatus, updated: false };
  }

  if (params.nextStatus === 'pending') {
    await serviceClient
      .from('trainer_bookings')
      .update({
        midtrans_transaction_id: params.transactionId ?? null,
        payment_type: params.paymentType ?? null,
      })
      .eq('id', params.bookingId)
      .eq('payment_status', 'unpaid');
    return { status: 'pending', updated: false };
  }

  if (params.nextStatus === 'paid') {
    const nextBookingStatus =
      params.currentBookingStatus === 'pending'
        ? 'approved'
        : params.currentBookingStatus;

    await serviceClient
      .from('trainer_bookings')
      .update({
        payment_status: 'paid',
        status: nextBookingStatus,
        paid_at: new Date().toISOString(),
        midtrans_transaction_id: params.transactionId ?? null,
        payment_type: params.paymentType ?? null,
      })
      .eq('id', params.bookingId)
      .eq('payment_status', 'unpaid');

    return { status: 'paid', updated: true };
  }

  // deny -> rejected, expire/cancel/failure -> cancelled
  await serviceClient
    .from('trainer_bookings')
    .update({
      status: params.nextStatus,
      midtrans_transaction_id: params.transactionId ?? null,
      payment_type: params.paymentType ?? null,
    })
    .eq('id', params.bookingId)
    .eq('payment_status', 'unpaid');

  return { status: params.nextStatus, updated: true };
}
