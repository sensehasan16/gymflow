import {
  corsHeaders,
  createServiceClient,
  jsonResponse,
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
      return jsonResponse(
        { error: 'MIDTRANS_SERVER_KEY belum diatur di Supabase Secrets' },
        500,
      );
    }

    const { data: payment, error: paymentErr } = await serviceClient
      .from('payments')
      .select(
        'id, method, status, order_id, payment_url, memberships(id, member_id, members(name, whatsapp, code), membership_plans(id, name, price))',
      )
      .eq('id', payment_id)
      .single();

    if (paymentErr || !payment) {
      return jsonResponse({ error: 'Transaksi tidak ditemukan' }, 404);
    }
    if (payment.method !== 'midtrans') {
      return jsonResponse({ error: 'Metode transaksi bukan Midtrans' }, 400);
    }
    if (payment.status !== 'pending') {
      return jsonResponse(
        { error: `Transaksi sudah berstatus ${payment.status}` },
        400,
      );
    }

    if (payment.order_id && payment.payment_url) {
      return jsonResponse({
        order_id: payment.order_id,
        payment_url: payment.payment_url,
      });
    }

    const membership = payment.memberships as Record<string, unknown>;
    const member = membership.members as Record<string, unknown>;
    const plan = membership.membership_plans as Record<string, unknown>;

    // Harga wajib diambil dari database (bukan dari aplikasi Flutter)
    const dbAmount = Number(plan.price);
    const orderId = `GF-${Date.now()}-${String(payment.id).slice(0, 8).toUpperCase()}`;

    const authString = btoa(`${serverKey}:`);
    const midtransRes = await fetch(
      'https://app.sandbox.midtrans.com/snap/v1/transactions',
      {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
          Authorization: `Basic ${authString}`,
        },
        body: JSON.stringify({
          transaction_details: {
            order_id: orderId,
            gross_amount: dbAmount,
          },
          item_details: [
            {
              id: String(plan.id),
              price: dbAmount,
              quantity: 1,
              name: `Paket ${String(plan.name)}`,
            },
          ],
          customer_details: {
            first_name: String(member.name),
            phone: String(member.whatsapp),
          },
        }),
      },
    );

    const midtransBody = await midtransRes.json();
    if (!midtransRes.ok || !midtransBody.redirect_url) {
      return jsonResponse(
        {
          error: 'Gagal membuat transaksi Midtrans Snap',
          details: midtransBody,
        },
        502,
      );
    }

    await serviceClient
      .from('payments')
      .update({
        amount: dbAmount,
        order_id: orderId,
        payment_url: midtransBody.redirect_url,
        reference: null,
        payment_type: null,
      })
      .eq('id', payment.id);

    return jsonResponse({
      order_id: orderId,
      payment_url: midtransBody.redirect_url,
      snap_token: midtransBody.token,
    });
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : 'Terjadi kesalahan' },
      500,
    );
  }
});
