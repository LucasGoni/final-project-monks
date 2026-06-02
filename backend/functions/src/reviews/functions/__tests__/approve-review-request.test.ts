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

const mockReviewRef = { _id: 'review-ref' };
const mockDocumentRef = { _id: 'document-ref' };

describe('approveReviewRequestLogic', () => {
  let mockTx: { get: jest.Mock; update: jest.Mock };
  let mockDoc: jest.Mock;

  beforeEach(() => {
    jest.clearAllMocks();
    mockTx = { get: jest.fn(), update: jest.fn() };
    mockDoc = jest.fn();
    const mockRunTransaction = jest.fn().mockImplementation(async (cb: Function) => cb(mockTx));
    const mockCollection = jest.fn().mockReturnValue({ doc: mockDoc });
    (getAdminFirestore as jest.Mock).mockReturnValue({
      collection: mockCollection,
      runTransaction: mockRunTransaction,
    });
  });

  it('returns success when review is Pendiente', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    const mockReviewSnap = { exists: true, data: () => ({ status: 'Pendiente', documentId: 'doc-1' }) };
    const mockDocSnap = { exists: true, data: () => ({ markdownContent: 'Hello World' }) };

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) return Promise.resolve(mockReviewSnap);
      if (ref === mockDocumentRef) return Promise.resolve(mockDocSnap);
      return Promise.reject(new Error(`Unexpected tx.get ref: ${JSON.stringify(ref)}`));
    });

    const result = await approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }));

    expect(result).toEqual({ success: true });
    expect(mockTx.update).toHaveBeenCalledTimes(2);
    expect(mockTx.update).toHaveBeenNthCalledWith(
      1,
      mockReviewRef,
      expect.objectContaining({ status: 'Aprobada', decidedAt: expect.anything() }),
    );
    expect(mockTx.update).toHaveBeenNthCalledWith(
      2,
      mockDocumentRef,
      expect.objectContaining({
        status: 'Publicado',
        publishedMarkdownContent: 'Hello World',
        updatedAt: expect.anything(),
      }),
    );
  });

  it('throws invalid-argument when reviewId is missing', async () => {
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow(AppError);
    await expect(approveReviewRequestLogic(makeRequest({}))).rejects.toThrow('Falta reviewId');
  });

  it('throws not-found when review does not exist', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({ exists: false });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('Review no encontrada');
  });

  it('throws failed-precondition when review is already decided', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({
      exists: true,
      data: () => ({ status: 'Aprobada' }),
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('La review ya fue decidida');
  });

  it('throws invalid-argument when review has no documentId', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef);
    mockTx.get.mockResolvedValueOnce({
      exists: true,
      data: () => ({ status: 'Pendiente' }),
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('La review no tiene documentId');
  });

  it('throws not-found when document does not exist', async () => {
    mockDoc.mockReturnValueOnce(mockReviewRef).mockReturnValueOnce(mockDocumentRef);

    mockTx.get.mockImplementation((ref) => {
      if (ref === mockReviewRef) return Promise.resolve({ exists: true, data: () => ({ status: 'Pendiente', documentId: 'doc-1' }) });
      if (ref === mockDocumentRef) return Promise.resolve({ exists: false });
      return Promise.reject(new Error(`Unexpected ref`));
    });

    await expect(
      approveReviewRequestLogic(makeRequest({ reviewId: 'rev-1' }))
    ).rejects.toThrow('Documento no encontrado');
  });
});
