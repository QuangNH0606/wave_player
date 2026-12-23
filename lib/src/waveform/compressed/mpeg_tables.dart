/// Prefix codes and band layouts fixed by the MPEG audio standards
/// (ISO/IEC 11172-3, 13818-3 and 14496-3).
///
/// Every prefix code here is complete, so its code words follow from the code
/// lengths alone once the symbols are listed in code order. Each entry is
/// `length * 289 + symbol`, packed as two base-86 characters.
library;

/// MP3 codes for value pairs, by table number. Symbols are `x * 16 + y`.
const Map<int, String> mp3PairCodes = {
  1: '2@20.w+G',
  2: '<X<89)98972@202?+G',
  3: '<X<89)98972?.x.h.g',
  5: 'CQCA@1<h?i?X@/?x<H<W<8<V2@202?+G',
  6: '@2?X<Y<i<g9*9H998p5a5p5o20.x2?2/',
  7: 'J[JKJZJYFsG+FcG9C3CpFBFrCoG*FqCBCa?j@@@?ByCACPBx?i@0@/?x<H98<8<V5`202?'
      '+G',
  8: 'M{MzJKG:J;JJFcG9FBC3CpFrG*G7FqCBCaC2@@ByC_CACPC1COBxCN<X<8<V5a5p.x202?'
      '.g',
  9: 'G<G,CSCrG;FBCcCCCqC3@P@3@BCoBy?z@A@2@?<J<x<Y<i9*9H<9<g998p5a5p5o2@202?'
      '2/',
  10: 'NFN6NEM}NDN5JMJ{J]JlJ=JzJLM{MzJjFeGYJkIdGWGIJKJ;FCJYJJC5D9FtFdJ+JXFRG8'
      'J:JIC4D)D(FBG7FbG)FqFAC2C`C_CACPBx?i@0@/?x<H<W<8<V5`202?+G',
  11: 'J~JnJ}J|JmJMJ{M}M{J]JlFuGZG-JKJZJ;JYCED:GKFD@qC5D8CTD+D(G+FcG9FBC3@bCD'
      'B{?l@aCpCRCoG*FqCBCaC2C`ByC_?y@1<I<h?X@/<X985a8p972@202?.g',
  12: 'J~JnG^G>G]GMG.G[GLCuCUGZG<CED:CeD,C5D9FDGWCTD+CdCsCcFCFB?|@b@aC4D(CSCr'
      'CCCq?k@P@3@BCoBy?z@A?j<j<x<Y<i@??X<g9*9H995a5p8p975N2@202?',
  13: 'knklhMduahaWaGaVa7aF`~ada6aDd6dq^5]}aca5]^^4]>^B^3]]]{].^A]l`m`]]-`=`<'
      'YxYZ]L][]k^?XEYiX5XtYYYvYhY,Y;W|Yu]j^/YtTLXdYXT<VSXDXsSsYIX4UcXSYWT[YH'
      'YVTKUqXrY*PdS3S2UrVFVEUCT{VDR{T;SrPcRzVATkV6U3V(TZUBUpV5UQUaTzR_Q+V4U2'
      'PrRkPbROTjU}UPU1R[U_UNQ9OJPQRiQyR@Q:R]QYRNMbMQO;N*RMQxMAO:R0PPO9RLQXR>'
      'QhMaO,QwQHMPR=QWNtQgQvNdQfQeKcIxKbM0O)NfMpM`NsN(NeJ0KRIwKQM/N7KPNUMoKC'
      'M_M~NTN6J/KBM}NDJ>K3N5MmNCM|N4NBFVGyIfK@JNK4JyMlN3FfGjFUJ=J-FTGXJ[IdJw'
      'J<JjJKJZJ,JiJ;DIFEGhFSGHFCGGJYJJFcG9FBC3CpFrG*G7FbG)FqC2@@ByC_CACP?i@0'
      '?X@/?x<H<W<8<V5`5O2?+G',
  15: 'VaVPV`V@S0V_V0V^V?VNUwS=V/VMRvRGS<RVS-RfRuR7S;S,RURtQ~S:ReR6S+QnS9RERs'
      'RTQ^UfSsODOpQ}S*QMR5OoNMOaN|OCO4RrQ|MuOnMeOmOQO`MTOlQ]S2MDOkNlOBN-N{O3'
      'O_NLOPMtO^N[OAMdN<OOO]NkO2MSNzO[MCOZPRRyN,ONNKO@MsNZL.O1NjNyN;O?McL-L,'
      'MRM2IzK+KhL+N+OIKvK:KXJRKuJrKgNiM1JBKtK*KWKVO9M0HSJ2JbKfIyK9KHKrJQKeJq'
      'JAK)HDKGK8J1JaHCKUIxHBKaJpKFJPKTK(K7J@H4G@G}FhH3FWH2IgKPGOGnG0G|FwG{J~'
      'IfG?GmFgGNG^GzDYFVGxG/GlG>G]FvGkGMG.CFDJC6DIG[FEGhG=GLFuGZG-CED:D,C5Ct'
      'D9FDGWCTD+CdCsCDD*C4FCGGCS@aCrCc?{@Q?k@PBzCo@3@B?z@A@2<x?j?Y<Y<i@??X<I'
      '<h<g999)988p972@5O5_2/',
  16: 'OiOxOXOwOHOvO8OuK`OtNoOsOrK?K/LQJvLPErJfLOG6I/I.I+JEa6dtde]~^2aRaAYo^6'
      '^4Y>YM]|]{Y.YL]L]z[t]KYJ]i[sX4UuEeFmFLC=EdUUY<YKXeYiXtYhY;XdYXXDVGUSY+'
      'Y:YfYWT[YeXcV)TKT{YVXrY9Y*VBV5Y8Y)U2Y7YPR|SrVATkV6U3V(TZUBUQTzU~TJTjU}'
      'PQUAU`UPTYUnU1Q*TiU@PaRXUOU0O[PsPcRlPrRkRjQ)UNU?MBR]QYR[R?MQRZRMRYPPQ9'
      'RLQXR>O,QHR=MPO+M@O*PORHQWR.Q8R<QgQvNsQ(QGMOR-QVNqQuQfNdQ7QEN6KRIwM/Np'
      'M_NcM~NTJ/KBNEM.IvKAN`MnNSNDM^NRN5MMK2MmNCIuK1K0M-M|J=JzN4MlJ-JyN3M{Id'
      'FTGXJwJ<JjJKJZJ,GIFSGHIcJgG:J;JJFcG9CpFRFBFrG*G7FbG)FqC2C`FAF~CACP?i@0'
      'BxCN?x<H<W<8<V5`5O2?+G',
  24: 'EbEqEQEpEAEoE1EnBMDxDhBLBKDWDGBJ@oBI@_BH@NBG@>BF@.BEBDC=EcFLOhOWOgOGOf'
      'OVO7OeOFOUN~OdO6OTOENnOcN}OSO5ODN^ObNmORNMOaN|8KOCO4N]OQPRRyM2L@N=NlKz'
      'JeKkL?N{NLL1L>K<KyMtMSJDJtL0L=KKKjKZL<I{L;JdL/K,KxJSK;KiL.KJKYJsKwJCL-'
      'J3L,IzK+KhL+JcKvK:KXKIJRKuJrKgOIM1JBKtK*KWJ2KsJbKfIyK9KHKrJQO9M0JAO)M/'
      'IwHEJqKVK)KGNpM.K@HDGpJ1JaHCKUIxKbJpG~H5JPK(GoFxH4G@G}FhH3H2GOGnG_G0G|'
      'FwG{G?GmFgGNG^GzFVGyG/GlG>G]FvGkGMFfGjFUG.G[GiIeK0G=GLFTIdJwD;FuFeD:Ce'
      'D,CtD9CTD+CdCsCDD*C4D)FCGGCSCrCcCCCqC3FBG7@PCRCb?z@A@2?j@@ByC_?y@1<I<h'
      '?X@/<X9)98<8<V5`5O5_5N',
};

/// MP3 code for four values of at most one. Symbols have one bit per value.
const String mp3QuadCode = '<A<E<C<D<=<;8w8t8q8x8z5P5O5R5V+G';

/// AAC spectral codebooks 1 to 11, by codebook number.
const Map<int, String> aacSpectralCodes = {
  1: '+p9Z8{9>9H9@9<9B96@9?l?|@-?x@)@K?z?Y?r@?@/?f@+@E?v@3@1?`@C?b@A?d?tG0FP'
      'F{FqFmFaF_FuG(FkFVFLFDFZFyFwFRF>FXFsG,G4FTG6IbIfJQJEIhI`InJMMbM9M=M^Mv'
      'M-MnM+L|MpMdM?M7L~M[Mt',
  2: '2W6;8{9@9<9>969B9H<X<L<e<a<g<]<B<q<w<:<Z<}<{<V<F<i<R<D<T<@=,<k<c<y@.@@'
      '?i?w@<@J@F?o?s@N?e?V?a@6@HCYC3B|C/BzBxC9CdC^CKCSC5B~CQCWCAClCZC2FvF=FU'
      'FWG7FCF|FOFEG/FtF?G1G5',
  3: '+G5j5O5W5Q9;8r<B<@<T<C<R<^?~?u?{CTBwBzC^CNFDFMFkFKG)FCFRFLFOFHFwFoFSFh'
      'FiJ4I~J(IpJIJ/JFI}IeInJQJ9IzJ=IvMnMYMKM`MQMrM=M<PhQ7Q3Q<P_Q=Q4PwPzSxTI'
      'T<WjWqWn[E[B[<[0[-___R',
  4: '5w5[5t5v5n5j5s5N5R5m938z8o8x8q8w@B@*@0@(@A@?@/@9?fC,CHC4C>CLCDC@C^CWCK'
      'CUC)C3BzC-C1C;B|C?CTBwFOFCFrG3G-FjFpG+J9JQJKIvInJOItJCJ)JUJ5JAJGJ;MmMs'
      'M=MnM-MbM9M^MvM?MtQ8Q,',
  5: '+p5n6)5x5v9G97959I?l@)@9?|C3CYC;CQC5CWC?CMC+CbCCCIFIFrG+FYFKG)FlF`FUFz'
      'FQFvIhJGIvJ=JKJCIlIpJ*IaJSJRM(MQMqM@MZMHM*MRMfM/M5M?L~MtM[MdMlM+PVQ8Q-'
      'PEPKQ5PUQ=Q7PMTUSlT^Sd',
  6: '5w6)5v5x5n6*5o6(5m<p<r<M<K<L<W<q<f<j<]<S<a<o<N<J<s?d@C@A?x?b@3@-?r@B?c'
      '?{@*@DC)C7C[C`CUC1C-CeF~FGFMFkFXG4FBF@FsG2FaFbFCF?F|FOFAG5G1FWG3FtFjIf'
      'InJEJOJMJUIdI^MvM-L|Mn',
  7: '+G27205W<G<@<F<8?o?a?h?n?XC1C8C*C?C+CGC9C2ByC>F`FRFhFBFoFfFKFaFZFYFiFS'
      'FpFLI{IcJ6J*J?J+J@J2J9ItJAJ:J3J,I|M^M,MZMSMbMLMTMcQ,P{P|Q-',
  8: '285`5V5X5O5a8n8~8p908y919*<Q<W<B<X<J<N<9<Y<R<a@(?k?c@*?s?z@+?Y?{?v?l@1'
      '@0?dC<CQCKCFCRBzCDCWCXC5CSCYC-CLC=FtFzFnFeFCF{F|FuJ5J>IdJE',
  9: '+G2<205]<Q<E<P<8?~?r?fCEBxC;CGC/CSC<C0FtFhFAFrG)F]FPFiG*G6FuIbI}JGIqJ2'
      'IrJpJ>JJJVJcIcJqJ(J3I~J?J}IsJdMtMkMwN:M,NFMTM`MSM-NRMxMHMlN7N*N-NSNGN;'
      'M<N.MyMmMbMaMUN`MoNDN<QtPiPMR)QhQBR5Q+Q]P]QiQuQ6QNPjP^R6R*PvQ8QCQ^R+PN'
      'QOR7QqQvQ,QDPkQjQkQ-Q~QEPwQ9T~TqUXT@UKTpUWULU?TMTrTYSoUYTfUSU@TZTsU4Sp'
      'UMU(U5UATtUZTgU*UNTuThXHXbXJXUXVXWXdX|XcXoX{XpX}X~]-]9]:]G',
  10: '5]5^5j938{8o8~9@9?949A<P<8<T<m<G<l<6<n<b<^<9<o<U<z?h@A@C@+@D@8@O?v@P@3'
      '@N?Y?i@,@E@Q@9CrC|CLC?CfD2C}C`C{BzD1C2D3C~CYC@CsD(C3CMD4CZCgD5ChGHG<G_'
      'G5G=G`FnG^FaFCGUGaF{GlFSGIGVGbGJGmG1GnFbGkFoGcG>GOF|GBGyJkKBK8ItK@K,Id'
      'JwK7J8JQJxKDIeKCJ+JlJ_K9JEIuKNK-KOKEJRKPKFKQJ9J`J|K:K2KMIfJFK.KRJ,JyNN'
      'M>NgNsN5MsN)NZNBNtM/N6N_N[NhNiM0NjNON]NlNCR=Q}QpR3R?PPR>R@',
  11: '5N5a<59(8o9:9*9;<J<k<l<X<[<8<m@D?k@E?|@F@6@2?X@U@V?}@G?l@W@7@XChD0CFD/'
      'D1CWC5CsCbF1F/F0D2F2CcCiByCPCyD-F3F.F4CGDACXD3CzD>F6DBD@F5DOC?C6CjF7DC'
      'F8DaF-D4DrCHC{E,F9DSDRCYCtF:E=DDCkD5DEBzGtIZHnFVGqI9GDI(FzGuGfFiGvH,H-'
      'IJG4GUGMH.GEGwGgFWH>FCH=H+H/G5FjH0F{GVH?GxH@H1HOFXG_HAGhF|GFH<G6HNHqGW'
      'HrFkIKGGHQKpKQK1KAImJWIdJFKrL8L;L)J5L<KBJxKcKbLJL*IyJVKmJEI{L(K2JGJhJi'
      'LLJXKsLKL+L=L,K8KtJ4KRLMJzKeL[KCKSLNKdJjKuLIJ6JyIzL?IeL>K3L-K4L]K~J{J7'
      'L_L^I|KTJYLOKEL@KDJkJHKfKvL.L`LaKFLZK5KIIfKVKUL/LPKhLQL0J|K6NwP*O?OBME'
      'O/O1ObOaOAO@NgOsOcORP+OrNzOPNxM/OQO4OSO2OdM2OtP,P-OCOuOVM0OeP.P/OTOhOv'
      'OfOEOwPRPPSOSAPSSP',
};

/// AAC scale factor code. Symbols are the difference plus 60.
const String aacScaleFactorCode =
    ',-2k6562669P9V<o<w<n<x@A@5@BCSCcCRCdCQG-FpFoG.JNJ6JOJ5JPJ4MrMqMsMtMRMP'
    'PqQ=PoPnQ>PmT_T4T`T3TaWQWOX+WMWPWNX*WL[L[NZjZk_k_1_._/_0_,_mbLbIbJfVeh'
    'efeUeSeTeRi~j(j)j*j+j:i}iwixiyizi{i|j-j4j5j6j7j8j9j3j.j/j0j1j2j;hxhzh{'
    'h|hwj,j=j<hvhyi*i+i-i/i,h}h~i)i(';

/// MP3 long block band edges for 44.1, 48, 32, 22.05, 24, 16, 11.025, 12 and
/// 8 kHz.
const List<List<int>> mp3LongBands = [
  [
    0, 4, 8, 12, 16, 20, 24, 30, 36, 44, 52, 62, 74, 90, 110, 134, 162, //
    196, 238, 288, 342, 418, 576,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 30, 36, 42, 50, 60, 72, 88, 106, 128, 156, //
    190, 230, 276, 330, 384, 576,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 30, 36, 44, 54, 66, 82, 102, 126, 156, 194, //
    240, 296, 364, 448, 550, 576,
  ],
  [
    0, 6, 12, 18, 24, 30, 36, 44, 54, 66, 80, 96, 116, 140, 168, 200, 238, //
    284, 336, 396, 464, 522, 576,
  ],
  [
    0, 6, 12, 18, 24, 30, 36, 44, 54, 66, 80, 96, 114, 136, 162, 194, 232, //
    278, 332, 394, 464, 540, 576,
  ],
  [
    0, 6, 12, 18, 24, 30, 36, 44, 54, 66, 80, 96, 116, 140, 168, 200, 238, //
    284, 336, 396, 464, 522, 576,
  ],
  [
    0, 6, 12, 18, 24, 30, 36, 44, 54, 66, 80, 96, 116, 140, 168, 200, 238, //
    284, 336, 396, 464, 522, 576,
  ],
  [
    0, 6, 12, 18, 24, 30, 36, 44, 54, 66, 80, 96, 116, 140, 168, 200, 238, //
    284, 336, 396, 464, 522, 576,
  ],
  [
    0, 12, 24, 36, 48, 60, 72, 88, 108, 132, 160, 192, 232, 280, 336, 400, //
    476, 566, 568, 570, 572, 574, 576,
  ],
];

/// MP3 short block band edges, in the same order as [mp3LongBands].
const List<List<int>> mp3ShortBands = [
  [
    0, 4, 8, 12, 16, 22, 30, 40, 52, 66, 84, 106, 136, 192, //
  ],
  [
    0, 4, 8, 12, 16, 22, 28, 38, 50, 64, 80, 100, 126, 192, //
  ],
  [
    0, 4, 8, 12, 16, 22, 30, 42, 58, 78, 104, 138, 180, 192, //
  ],
  [
    0, 4, 8, 12, 18, 24, 32, 42, 56, 74, 100, 132, 174, 192, //
  ],
  [
    0, 4, 8, 12, 18, 26, 36, 48, 62, 80, 104, 136, 180, 192, //
  ],
  [
    0, 4, 8, 12, 18, 26, 36, 48, 62, 80, 104, 134, 174, 192, //
  ],
  [
    0, 4, 8, 12, 18, 26, 36, 48, 62, 80, 104, 134, 174, 192, //
  ],
  [
    0, 4, 8, 12, 18, 26, 36, 48, 62, 80, 104, 134, 174, 192, //
  ],
  [
    0, 8, 16, 24, 36, 52, 72, 96, 124, 160, 162, 164, 166, 192, //
  ],
];

/// Distinct AAC long window band edges, see [aacLongBandsByRate].
const List<List<int>> aacLongBands = [
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 64, 72, 80, //
    88, 96, 108, 120, 132, 144, 156, 172, 188, 212, 240, 276, 320, 384,
    448, 512, 576, 640, 704, 768, 832, 896, 960, 1024,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 48, 52, 56, 64, 72, 80, //
    88, 100, 112, 124, 140, 156, 172, 192, 216, 240, 268, 304, 344, 384,
    424, 464, 504, 544, 584, 624, 664, 704, 744, 784, 824, 864, 904, 944,
    984, 1024,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 48, 56, 64, 72, 80, 88, 96, //
    108, 120, 132, 144, 160, 176, 196, 216, 240, 264, 292, 320, 352, 384,
    416, 448, 480, 512, 544, 576, 608, 640, 672, 704, 736, 768, 800, 832,
    864, 896, 928, 1024,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 48, 56, 64, 72, 80, 88, 96, //
    108, 120, 132, 144, 160, 176, 196, 216, 240, 264, 292, 320, 352, 384,
    416, 448, 480, 512, 544, 576, 608, 640, 672, 704, 736, 768, 800, 832,
    864, 896, 928, 960, 992, 1024,
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 36, 40, 44, 52, 60, 68, 76, 84, 92, //
    100, 108, 116, 124, 136, 148, 160, 172, 188, 204, 220, 240, 260, 284,
    308, 336, 364, 396, 432, 468, 508, 552, 600, 652, 704, 768, 832, 896,
    960, 1024,
  ],
  [
    0, 8, 16, 24, 32, 40, 48, 56, 64, 72, 80, 88, 100, 112, 124, 136, 148, //
    160, 172, 184, 196, 212, 228, 244, 260, 280, 300, 320, 344, 368, 396,
    424, 456, 492, 532, 572, 616, 664, 716, 772, 832, 896, 960, 1024,
  ],
  [
    0, 12, 24, 36, 48, 60, 72, 84, 96, 108, 120, 132, 144, 156, 172, 188, //
    204, 220, 236, 252, 268, 288, 308, 328, 348, 372, 396, 420, 448, 476,
    508, 544, 580, 620, 664, 712, 764, 820, 880, 944, 1024,
  ],
];

/// Index into [aacLongBands] for each AAC sampling frequency index.
const List<int> aacLongBandsByRate = [0, 0, 1, 2, 2, 3, 4, 4, 5, 5, 5, 6];

/// Distinct AAC short window band edges, see [aacShortBandsByRate].
const List<List<int>> aacShortBands = [
  [
    0, 4, 8, 12, 16, 20, 24, 32, 40, 48, 64, 92, 128, //
  ],
  [
    0, 4, 8, 12, 16, 20, 28, 36, 44, 56, 68, 80, 96, 112, 128, //
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 36, 44, 52, 64, 76, 92, 108, 128, //
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 32, 40, 48, 60, 72, 88, 108, 128, //
  ],
  [
    0, 4, 8, 12, 16, 20, 24, 28, 36, 44, 52, 60, 72, 88, 108, 128, //
  ],
];

/// Index into [aacShortBands] for each AAC sampling frequency index.
const List<int> aacShortBandsByRate = [0, 0, 0, 1, 1, 1, 2, 2, 3, 3, 3, 4];
