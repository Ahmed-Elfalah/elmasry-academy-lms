const role = new URLSearchParams(location.search).get('role') || 'owner';
const ops = ['dashboard.operational.read'];
const finance = ['dashboard.finance.read', 'finance.cash_boxes.read'];
export const useAuth = () => ({
  isOwner: role === 'owner', authorizationReady: true, isAdmin: true,
  permissions: role === 'owner' ? [...ops,...finance,'finance.cash_boxes.create','finance.cash_boxes.update','finance.cash_boxes.archive','finance.transfers.create','finance.payments.record','finance.payments.void','finance.payments.export','enrollments.pricing.override'] : role === 'finance' ? finance : role === 'reader' ? ['finance.cash_boxes.read'] : ops,
});
