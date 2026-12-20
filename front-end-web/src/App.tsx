import { QueryClientProvider } from '@tanstack/react-query';
import { BrowserRouter } from 'react-router-dom';
import { createQueryClient } from './core/api/queryClient';
import { AuthProvider } from './core/auth/AuthContext';
import { AppRoutes } from './core/router/routes';
import { ToastProvider } from './core/ui/Toast';

const defaultQueryClient = createQueryClient();

export function App() {
  return (
    <QueryClientProvider client={defaultQueryClient}>
      <ToastProvider>
        <AuthProvider>
          <BrowserRouter>
            <AppRoutes />
          </BrowserRouter>
        </AuthProvider>
      </ToastProvider>
    </QueryClientProvider>
  );
}

export default App;
