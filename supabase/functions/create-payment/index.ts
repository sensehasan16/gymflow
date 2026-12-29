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

    const body = await req.json();
    const paymentId = body?.payment_id as string | undefined;
    const bookingId = body?.booking_id as string | undefined;

    if (!paymentId && !bookingId) {
      return jsonResponse(
        { error: 'payment_id atau booking_id wajib diisi' },
        400,
      );
    }

    const serverKey = Deno.env.get('MIDTRANS_SERVER_KEY');
    if (!serverKey) {
      return jsonResponse(
        { error: 'MIDTRANS_SERVER_KEY belum diatur di Supabase Secrets' },
        500,
      );
    }

    // =========================================================================
    // Alur B: Pembayaran Midtrans untuk Booking Trainer
    // =========================================================================
    if (bookingId) {
      const { data: booking, error: bookingErr } = await serviceClient
        .from('trainer_bookings')
        .select(
          'id, status, payment_method, payment_status, session_price, total_amount, order_id, payment_url, members(name, whatsapp, code), trainers(id, name), trainer_booking_dates(booking_date)',
        )
        .eq('id', bookingId)
        .single();

      if (bookingErr || !booking) {
        return jsonResponse({ error: 'Booking trainer tidak ditemukan' }, 404);
      }
      if (booking.payment_method !== 'midtrans') {
        return jsonResponse(
          { error: 'Metode pembayaran booking ini bukan Midtrans' },
          400,
        );
      }
      if (booking.payment_status === 'paid') {
        return jsonResponse({ error: 'Booking ini sudah berstatus Lunas' }, 400);
      }
      if (booking.status === 'cancelled' || booking.status === 'rejected') {
        return jsonResponse(
          { error: `Booking sudah berstatus ${booking.status}` },
          400,
        );
      }

      if (booking.order_id && booking.payment_url) {
        return jsonResponse({
          order_id: booking.order_id,
          payment_url: booking.payment_url,
        });
      }

      const member = (booking.members ?? {}) as Record<string, unknown>;
      const trainer = (booking.trainers ?? {}) as Record<string, unknown>;
      const bookingDates = Array.isArray(booking.trainer_booking_dates)
        ? booking.trainer_booking_dates
        : [];
      const daysCount = Math.max(bookingDates.length, 1);
      const unitPrice = Number(booking.session_price ?? 0);
      const dbTotal =
        unitPrice > 0
          ? unitPrice * daysCount
          : Number(booking.total_amount ?? 0);

      if (dbTotal <= 0) {
        return jsonResponse(
          { error: 'Total biaya booking tidak valid di database' },
          400,
        );
      }

      const orderId = `GFB-${Date.now()}-${String(booking.id).slice(0, 8).toUpperCase()}`;
      const authString = btoa(`${serverKey}:`);
      const itemName = `Sesi Trainer ${String(trainer.name ?? 'GymFlow')}`
        .slice(0, 48);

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
              gross_amount: dbTotal,
            },
            item_details: [
              {
                id: String(trainer.id ?? booking.id),
                price: unitPrice > 0 ? unitPrice : dbTotal,
                quantity: unitPrice > 0 ? daysCount : 1,
                name: itemName,
              },
            ],
            customer_details: {
              first_name: String(member.name ?? 'Member'),
              phone: String(member.whatsapp ?? ''),
            },
          }),
        },
      );

      const midtransBody = await midtransRes.json();
      if (!midtransRes.ok || !midtransBody.redirect_url) {
        return jsonResponse(
          {
            error: 'Gagal membuat transaksi Midtrans Snap untuk booking',
            details: midtransBody,
          },
          502,
        );
      }

      await serviceClient
        .from('trainer_bookings')
        .update({
          total_amount: dbTotal,
          order_id: orderId,
          payment_url: midtransBody.redirect_url,
          payment_type: null,
        })
        .eq('id', booking.id);

      return jsonResponse({
        order_id: orderId,
        payment_url: midtransBody.redirect_url,
        snap_token: midtransBody.token,
      });
    }

    // =========================================================================
    // Alur A: Pembayaran Midtrans untuk Paket Membership
    // =========================================================================
    const { data: payment, error: paymentErr } = await serviceClient
      .from('payments')
      .select(
        'id, method, status, order_id, payment_url, memberships(id, member_id, members(name, whatsapp, code), membership_plans(id, name, price))',
      )
      .eq('id', paymentId!)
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
