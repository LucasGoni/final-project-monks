import { CallableRequest } from 'firebase-functions/v2/https';
import { approveReviewRequestLogic } from '../approve-review-request';
import { getAdminFirestore } from '../../../core/firebase/admin-app';
import { AppError } from '../../../shared/errors/app-error';

jest.mock('../../../core/firebase/admin-app.js', () => ({
  getAdminFirestore: jest.fn(),
}));

jest.mock('../../../shared/auth/assert-admin.js', () => ({
  assertAdmin: jest.fn().mockResolvedValue({ uid: 'admin-uid' }),
}));

const makeRequest = (data: object) =>
  ({ auth: { uid: 'admin-uid', token: {} }, data }) as unknown as CallableRequest;

describe('approveReviewRequestLogic', () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockDocRef: object;

  beforeEach(() => {
    jest.clearAllMocks();
    mockDocRef = {};
    mockTx = { get: jest.fn(), update: jest.fn() };
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));
    const mockDoc = jest.fn().mockReturnValue(mockDocRef);
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
      runTransaction: mockRunTransaction,
    });
  });

  it('returns success when review is Pendiente', async () => {
    mockTx.get.mockResolvedValue({
      exists: true,
      data: () => ({ status: 'Pendiente' }),
    });

    const result = await approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledWith(mockDocRef, expect.objectContaining({ status: 'Aprobada' }));
  });

  it('throws invalid-argument when reviewId is missing', async () => {
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow(AppError);
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow('Falta reviewId');
  });

  it('throws not-found when review does not exist', async () => {
    mockTx.get.mockResolvedValue({ exists: false });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('Review no encontrada');
  });

  it('throws failed-precondition when review is already decided', async () => {
    mockTx.get.mockResolvedValue({
      exists: true,
      data: () => ({ status: 'Aprobada' }),
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('La review ya fue decidida');
  });
});
