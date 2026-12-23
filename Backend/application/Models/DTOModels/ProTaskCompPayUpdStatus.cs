using System.ComponentModel.DataAnnotations;

namespace application.Models.DTOModels
{
    public class ProTaskCompPayUpdStatus
    {

        [Required]
        public int TaskCompletePaymentId { get; set; }


        [Required]
        public int BookId { get; set; }

    }
}
