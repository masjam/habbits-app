<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Habit;
use App\Models\HabitLog;
use App\Models\MenstruationLog;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

class DashboardController extends Controller
{
    public function index(Request $request)
    {
        $user = Auth::user();

        // 1. Identifikasi Mode Haid
        $isSedangHaid = false;
        if ($user->gender === 'P') {
            $isSedangHaid = MenstruationLog::where('user_id', $user->id)
                ->whereNull('waktu_selesai')
                ->exists();
        }

        // 2. Statistik Skor
        $today        = Carbon::today();
        $startOfMonth = Carbon::now()->startOfMonth();
        $endOfMonth   = Carbon::now()->endOfMonth();

        $skorHariIni = HabitLog::where('user_id', $user->id)
            ->whereDate('tanggal', $today)
            ->sum('skor_diperoleh');

        $skorBulanIni = HabitLog::where('user_id', $user->id)
            ->whereBetween('tanggal', [$startOfMonth, $endOfMonth])
            ->sum('skor_diperoleh');

        // 3. Cap & Target (Singkat)
        $skorMaksimalHariIni = Habit::where('status_aktif', true)
            ->when($isSedangHaid, function ($query) {
                $query->where('hide_saat_haid', false);
            }, function ($query) {
                $query->where('is_pengganti_haid', false);
            })
            ->sum('skor_maksimal');

        $daysInMonth = Carbon::now()->daysInMonth;
        $skorMaksimalBulanIni = $skorMaksimalHariIni * $daysInMonth;

        return response()->json([
            'success' => true,
            'message' => 'Data dashboard berhasil diambil',
            'data' => [
                'skorHariIni' => (int) $skorHariIni,
                'skorMaksimalHariIni' => (int) $skorMaksimalHariIni,
                'skorBulanIni' => (int) $skorBulanIni,
                'skorMaksimalBulanIni' => (int) $skorMaksimalBulanIni,
                'isSedangHaid' => $isSedangHaid,
                'user' => [
                    'id' => $user->id,
                    'name' => $user->name,
                    'email' => $user->email,
                    'gender' => $user->gender,
                    'current_streak' => $user->current_streak ?? 0,
                ],
            ]
        ]);
    }
}
