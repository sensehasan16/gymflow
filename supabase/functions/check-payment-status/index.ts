import {
  applyMidtransPaymentResult,
  corsHeaders,
  createServiceClient,
  jsonResponse,
  mapMidtransStatus,
  requireAdmin,
} from '../_shared/midtrans_helper.ts';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const serviceClient = createServiceClient();
    const adminCheck = await requireAdmin(req, serviceClient);
    if (adminCheck instanceof Response) return adminCheck;

    const { payment_id } = await req.json();
    if (!payment_id) {
      return jsonResponse({ error: 'payment_id wajib diisi' }, 400);
    }

    const serverKey = Deno.env.get('MIDTRANS_SERVER_KEY');
    if (!serverKey) {
      return jsonResponse({ error: 'MIDTRANS_SERVER_KEY belum diatur' }, 500);
    }

    const { data: payment, error: findErr } = await serviceClient
      .from('payments')
      .select(
        'id, order_id, status, membership_id, memberships(id, member_id, membership_plans(duration_days))',
      )
      .eq('id', payment_id)
      .single();

    if (findErr || !payment) {
      return jsonResponse({ error: 'Transaksi tidak ditemukan' }, 404);
    }
    if (!payment.order_id) {
      return jsonResponse({ error: 'Order Midtrans belum dibuat' }, 400);
    }
    if (payment.status !== 'pending') {
      return jsonResponse({ status: payment.status, updated: false });
    }

    const authString = btoa(`${serverKey}:`);
    const statusRes = await fetch(
      `https://api.sandbox.midtrans.com/v2/${payment.order_id}/status`,
      {
        headers: {
          Accept: 'application/json',
          Authorization: `Basic ${authString}`,
        },
      },
    );

    const statusBody = await statusRes.json();
    if (statusRes.status === 404 || statusBody.status_code === '404') {
      return jsonResponse({
        status: 'pending',
        updated: false,
        message: 'Member belum memilih metode pembayaran di Midtrans',
      });
    }
    if (!statusRes.ok) {
      return jsonResponse(
        { error: 'Gagal mengecek status ke Midtrans', details: statusBody },
        502,
      );
    }

    const membership = payment.memberships as Record<string, unknown>;
    const plan = membership.membership_plans as Record<string, unknown>;
    const nextStatus = mapMidtransStatus(
      String(statusBody.transaction_status ?? ''),
      statusBody.fraud_status ? String(statusBody.fraud_status) : undefined,
    );

    const result = await applyMidtransPaymentResult(serviceClient, {
      paymentId: String(payment.id),
      membershipId: String(payment.membership_id),
      memberId: String(membership.member_id),
      durationDays: Number(plan.duration_days),
      currentStatus: String(payment.status),
      nextStatus,
      transactionId: statusBody.transaction_id
        ? String(statusBody.transaction_id)
        : undefined,
      paymentType: statusBody.payment_type
        ? String(statusBody.payment_type)
        : undefined,
    });

    return jsonResponse(result);
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : 'Terjadi kesalahan' },
      500,
    );
  }
});
