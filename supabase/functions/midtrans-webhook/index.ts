import {
  applyMidtransBookingResult,
  applyMidtransPaymentResult,
  createServiceClient,
  jsonResponse,
  mapMidtransStatus,
  sha512Hex,
} from '../_shared/midtrans_helper.ts';

// Webhook Midtrans dipanggil langsung oleh server Midtrans (--no-verify-jwt).
// Mendukung order Membership (GF-...) dan order Booking Trainer (GFB-...).
Deno.serve(async (req) => {
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  try {
    const serverKey = Deno.env.get('MIDTRANS_SERVER_KEY');
    if (!serverKey) {
      return jsonResponse({ error: 'MIDTRANS_SERVER_KEY belum diatur' }, 500);
    }

    const payload = await req.json();
    const orderId = String(payload.order_id ?? '');
    const statusCode = String(payload.status_code ?? '');
    const grossAmount = String(payload.gross_amount ?? '');
    const signatureKey = String(payload.signature_key ?? '');
    const transactionStatus = String(payload.transaction_status ?? '');
    const fraudStatus = payload.fraud_status
      ? String(payload.fraud_status)
      : undefined;
    const transactionId = payload.transaction_id
      ? String(payload.transaction_id)
      : undefined;
    const paymentType = payload.payment_type
      ? String(payload.payment_type)
      : undefined;

    if (!orderId || !statusCode || !grossAmount || !signatureKey) {
      return jsonResponse({ error: 'Payload webhook tidak lengkap' }, 400);
    }

    const expectedSignature = await sha512Hex(
      `${orderId}${statusCode}${grossAmount}${serverKey}`,
    );
    if (expectedSignature !== signatureKey) {
      return jsonResponse({ error: 'Signature key tidak valid' }, 403);
    }

    const serviceClient = createServiceClient();
    const nextStatus = mapMidtransStatus(transactionStatus, fraudStatus);

    // 1. Cek pada tabel payments (Paket Membership)
    const { data: payment } = await serviceClient
      .from('payments')
      .select(
        'id, amount, status, membership_id, memberships(id, member_id, membership_plans(duration_days))',
      )
      .eq('order_id', orderId)
      .maybeSingle();

    if (payment) {
      if (Math.round(Number(grossAmount)) !== Number(payment.amount)) {
        return jsonResponse({ error: 'Nominal tidak sesuai' }, 400);
      }

      const membership = payment.memberships as Record<string, unknown>;
      const plan = membership.membership_plans as Record<string, unknown>;

      const result = await applyMidtransPaymentResult(serviceClient, {
        paymentId: String(payment.id),
        membershipId: String(payment.membership_id),
        memberId: String(membership.member_id),
        durationDays: Number(plan.duration_days),
        currentStatus: String(payment.status),
        nextStatus,
        transactionId,
        paymentType,
      });

      return jsonResponse({ ok: true, ...result });
    }

    // 2. Cek pada tabel trainer_bookings (Booking Personal Trainer)
    const { data: booking } = await serviceClient
      .from('trainer_bookings')
      .select('id, total_amount, status, payment_status')
      .eq('order_id', orderId)
      .maybeSingle();

    if (booking) {
      if (
        Math.round(Number(grossAmount)) !== Number(booking.total_amount ?? 0)
      ) {
        return jsonResponse({ error: 'Nominal booking tidak sesuai' }, 400);
      }

      const result = await applyMidtransBookingResult(serviceClient, {
        bookingId: String(booking.id),
        currentBookingStatus: String(booking.status),
        currentPaymentStatus: String(booking.payment_status),
        nextStatus,
        transactionId,
        paymentType,
      });

      return jsonResponse({ ok: true, ...result });
    }

    return jsonResponse({ error: 'Order tidak ditemukan' }, 404);
  } catch (err) {
    return jsonResponse(
      { error: err instanceof Error ? err.message : 'Terjadi kesalahan' },
      500,
    );
  }
});
