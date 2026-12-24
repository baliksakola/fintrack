part of 'dashboard_screen.dart';

class _CalendarPage extends StatefulWidget {
  const _CalendarPage({required this.database});
  final AppDatabase database;
  @override
  State<_CalendarPage> createState()=>_CalendarPageState();
}

class _CalendarPageState extends State<_CalendarPage>{
  DateTime _month=DateTime(DateTime.now().year,DateTime.now().month);
  @override
  Widget build(BuildContext context){
    final start=DateTime(_month.year,_month.month);
    final end=DateTime(_month.year,_month.month+1);
    final palette = Theme.of(context).colorScheme;
    return ListView(padding:const EdgeInsets.fromLTRB(16,12,16,28),children:[
      Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: Ink(decoration: BoxDecoration(gradient: AppTheme.cardGradient), child: Row(children:[
          IconButton(
            color: Colors.white,
            tooltip: 'Bulan sebelumnya',
            onPressed:()=>setState(()=>_month=DateTime(_month.year,_month.month-1)),
            icon:const Icon(Icons.chevron_left),
          ),
          Expanded(child:Text(
            DateFormat('MMMM yyyy','id_ID').format(_month),
            textAlign:TextAlign.center,
            style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700,color:Colors.white),
          )),
          IconButton(
            color: Colors.white,
            tooltip: 'Bulan berikutnya',
            onPressed:()=>setState(()=>_month=DateTime(_month.year,_month.month+1)),
            icon:const Icon(Icons.chevron_right),
          ),
        ])),
      ),
      StreamBuilder<int>(
        stream: widget.database.watchTotalBalance(),
        builder: (context, balanceSnapshot) =>
        StreamBuilder<List<Bill>>(stream:widget.database.watchBills(),builder:(context,bs)=>StreamBuilder<List<Debt>>(stream:widget.database.watchDebts(),builder:(context,ds){
          final bills=(bs.data??<Bill>[]).where((b)=>!b.isPaid&&!b.dueDate.isBefore(start)&&b.dueDate.isBefore(end)).toList();
          final debts=(ds.data??<Debt>[]).where((d)=>d.dueDate!=null&&!d.dueDate!.isBefore(start)&&d.dueDate!.isBefore(end)).toList();
          return FutureBuilder<List<int>>(
            future: Future.wait(debts.map((d)=>widget.database.debtRemaining(d.id))),
            builder: (context, remainingSnapshot) {
              final remaining=remainingSnapshot.data??debts.map((d)=>d.amount).toList();
              final events=<_CalendarEvent>[];
              for(final b in bills){events.add(_CalendarEvent(date:b.dueDate,title:b.title,detail:b.category,amount:b.amount,income:false,type:'Tagihan'));}
              for(var i=0;i<debts.length;i++){final d=debts[i];final amount=remaining[i];if(amount>0)events.add(_CalendarEvent(date:d.dueDate!,title:d.title,detail:d.partyName,amount:amount,income:d.direction=='receivable',type:d.direction=='receivable'?'Piutang':'Utang'));}
              events.sort((a,b)=>a.date.compareTo(b.date));
              final outgoing=events.where((e)=>!e.income).fold<int>(0,(sum,e)=>sum+e.amount);
              final incoming=events.where((e)=>e.income).fold<int>(0,(sum,e)=>sum+e.amount);
              final balance=balanceSnapshot.data??0;
              final shortfall=(outgoing-balance).clamp(0,1<<62);
              final surplus=(balance-outgoing).clamp(0,1<<62);
              return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Card(margin:EdgeInsets.zero,child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Text('Ringkasan kemampuan bayar',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),
                  const SizedBox(height:12),
                  _OverviewLine(label:'Saldo rekening aktif saat ini',value:_rupiah.format(balance),strong:true),
                  _OverviewLine(label:'Total kewajiban bulan ini',value:_rupiah.format(outgoing),color:palette.error),
                  _OverviewLine(label:'Piutang jatuh tempo bulan ini',value:_rupiah.format(incoming),color:AppTheme.income),
                  const Divider(height:20),
                  Container(width:double.infinity,padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:(shortfall>0?palette.error:AppTheme.income).withValues(alpha:0.08),borderRadius:BorderRadius.circular(15),border:Border.all(color:(shortfall>0?palette.error:AppTheme.income).withValues(alpha:0.18))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                    Text(shortfall>0?'Kekurangan dana':'Saldo mencukupi',style:TextStyle(fontWeight:FontWeight.w700,color:shortfall>0?palette.error:AppTheme.income)),
                    const SizedBox(height:4),
                    Text(_rupiah.format(shortfall>0?shortfall:surplus),style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800,color:shortfall>0?palette.error:AppTheme.income)),
                    Text(shortfall>0?'Perlu disiapkan untuk menutup kewajiban bulan ini.':'Perkiraan sisa saldo setelah kewajiban bulan ini.',style:Theme.of(context).textTheme.bodySmall),
                  ])),
                  const SizedBox(height:6),
                  Text('Piutang ditampilkan terpisah dan belum dianggap sebagai uang tersedia.',style:Theme.of(context).textTheme.bodySmall),
                ]))),
                const SizedBox(height:14),
                Row(children:[Expanded(child:_OverviewMetric(title:'Kewajiban',value:outgoing,color:palette.error)),const SizedBox(width:8),Expanded(child:_OverviewMetric(title:'Piutang',value:incoming,color:AppTheme.income))]),
                const SizedBox(height:12),Text('Agenda keuangan',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800,letterSpacing:-0.3)),
          if(events.isEmpty)const Card(child:Padding(padding:EdgeInsets.all(14),child:Text('Tidak ada tagihan atau jatuh tempo bulan ini.')))
          else ...events.map((e) {
            final accent = e.income
                ? AppTheme.income
                : e.type == 'Tagihan'
                    ? palette.error
                    : const Color(0xFFB7791F);
            return Card(
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: _MenuIcon(
                  e.income ? Icons.south_west_rounded : e.type == 'Tagihan'
                      ? Icons.receipt_long_rounded
                      : Icons.event_available_rounded,
                  color: accent,
                ),
                title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${DateFormat('dd MMM yyyy','id_ID').format(e.date)} • ${e.type} • ${e.detail}'),
                trailing: Text(
                  '${e.income?'+':'-'}${_rupiah.format(e.amount)}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: accent),
                ),
              ),
            );
          }),
              ]);
            },
          );
        })),
      ),
    ]);
  }
}

class _CalendarEvent{
  const _CalendarEvent({required this.date,required this.title,required this.detail,required this.amount,required this.income,required this.type});
  final DateTime date;final String title;final String detail;final int amount;final bool income;final String type;
}
